-- win-dependency-check.lua
--
-- Checks that all EXE and DLL files of the distribution are linked
-- statically, so that they need nothing but Windows itself and lua.dll.
--
--   lua win-dependency-check.lua [-v] <distribution folder>
--
-- The names of the needed DLLs are read directly from the import tables of
-- each file, normal and delay-loaded ones. No other program is necessary,
-- so the check runs in every command prompt. DLLs that a program loads by
-- itself with LoadLibrary are not in these tables and are not found.
--
-- Files in lib/3rdparty are not checked, only counted. The user puts them
-- there, for example the Oracle Instant Client; the distribution has none.
--
-- Exit code: 0 = all files are right, 1 = at least one file needs another
-- DLL or cannot be read, or the folder contains no EXE and DLL files.

local lfs = require "lfs"
local argparse = require "argparse"

-- DLLs that every file may need. Do not add the runtime libraries of the
-- compiler here (vcruntime140.dll, msvcp140.dll, api-ms-win-crt-*.dll,
-- libmmd.dll ...): they are not part of all supported versions of Windows.
local ALLOWED = {}
for name in ([[
   lua.dll

   advapi32.dll bcrypt.dll comctl32.dll comdlg32.dll crypt32.dll
   dbghelp.dll dnsapi.dll dwmapi.dll gdi32.dll imm32.dll iphlpapi.dll
   kernel32.dll mpr.dll msimg32.dll ncrypt.dll netapi32.dll normaliz.dll
   ntdll.dll odbc32.dll ole32.dll oleacc.dll oleaut32.dll opengl32.dll
   rpcrt4.dll rstrtmgr.dll secur32.dll setupapi.dll shell32.dll
   shlwapi.dll user32.dll userenv.dll uxtheme.dll version.dll
   webservices.dll winhttp.dll wininet.dll winmm.dll winspool.drv
   wintrust.dll wldap32.dll ws2_32.dll wsock32.dll
]]):gmatch("%S+") do
   ALLOWED[name] = true
end

-- DLLs that only one file may need, because the user installs them. The key
-- is the end of the path in lower case.
local ALLOWED_FOR = {
   ["/luadaqmx.dll"] = { ["nicaiu.dll"] = true },       -- NI-DAQmx driver
   ["/luasql/oci8.dll"] = { ["oci.dll"] = true },       -- Oracle client
   -- example of LuaCOM, 32-bit, runtime library of Visual Basic 6
   ["/pruebasafearrayvb.dll"] = { ["msvbvm60.dll"] = true },
}

-- folder for the DLLs of the user, relative to the distribution, lower case
local USER_FOLDER = "lib/3rdparty/"

-- indices of the import tables in the data directories of a PE file
local DIR_IMPORT, DIR_DELAY_IMPORT = 1, 13

-- like assert, but without the position in this script in the message
local function check(condition, message)
   if not condition then error(message, 0) end
   return condition
end

-- Returns the names of all DLLs in the import tables of the file as a list.
-- Raises an error if the file is not a valid PE file.
local function importedDlls(path)
   local file = check(io.open(path, "rb"))
   local data = check(file:read("a"))
   file:close()

   -- unpacks values at an offset that starts at 0, as in the PE format
   local function get(format, offset)
      local values = table.pack(
         pcall(string.unpack, "<" .. format, data, offset + 1))
      check(values[1], "file is damaged")
      return table.unpack(values, 2, values.n)
   end

   check(data:sub(1, 2) == "MZ", "not an EXE or DLL file")
   local pe = get("I4", 0x3C)
   check(get("c4", pe) == "PE\0\0", "PE header not found")
   local sectionCount = get("I2", pe + 6)
   local optionalSize = get("I2", pe + 20)
   local optional = pe + 24
   local magic = get("I2", optional)
   check(magic == 0x10B or magic == 0x20B, "unknown PE format")
   local is64 = magic == 0x20B
   local imageBase = is64 and get("I8", optional + 24)
      or get("I4", optional + 28)
   local directories = optional + (is64 and 112 or 96)
   local directoryCount = get("I4", directories - 4)

   -- converts an address in the loaded image to an offset in the file
   local function toOffset(rva)
      for i = 0, sectionCount - 1 do
         local size, start, rawSize, raw =
            get("I4I4I4I4", optional + optionalSize + 40 * i + 8)
         if rva >= start and rva < start + math.max(size, rawSize) then
            return raw + rva - start
         end
      end
      error("file is damaged", 0)
   end

   local names = {}

   -- walks through a table of descriptors, the last one has no name
   local function collect(directory, descriptorSize, nameField, isRva)
      if directory >= directoryCount then return end
      local rva = get("I4", directories + 8 * directory)
      if rva == 0 then return end
      local descriptor = toOffset(rva)
      while true do
         local name = get("I4", descriptor + nameField)
         if name == 0 then break end
         if not isRva(descriptor) then name = name - imageBase end
         names[#names + 1] = get("z", toOffset(name))
         descriptor = descriptor + descriptorSize
      end
   end

   collect(DIR_IMPORT, 20, 12, function() return true end)
   -- very old compilers write absolute addresses here, bit 0 is then 0
   collect(DIR_DELAY_IMPORT, 32, 4, function(descriptor)
      return get("I4", descriptor) & 1 == 1
   end)
   return names
end

-- Appends the paths of all EXE and DLL files below the folder to the list.
local function findFiles(folder, list)
   for entry in lfs.dir(folder) do
      if entry ~= "." and entry ~= ".." then
         local path = folder .. "/" .. entry
         local lower = entry:lower()
         if lfs.attributes(path, "mode") == "directory" then
            findFiles(path, list)
         elseif lower:find("%.exe$") or lower:find("%.dll$") then
            list[#list + 1] = path
         end
      end
   end
   return list
end

-- Returns the DLLs in the list that the file must not need.
local function unexpectedDlls(path, dlls)
   local lowerPath = path:lower()
   local exceptions = {}
   for ending, names in pairs(ALLOWED_FOR) do
      if lowerPath:sub(-#ending) == ending then exceptions = names end
   end
   local unexpected = {}
   for _, dll in ipairs(dlls) do
      local name = dll:lower()
      if not (ALLOWED[name] or exceptions[name]) then
         unexpected[#unexpected + 1] = dll
      end
   end
   return unexpected
end

local parser = argparse("win-dependency-check.lua",
   "Checks that the EXE and DLL files of the distribution need no DLLs"
   .. " except those of Windows and lua.dll.")
parser:argument("folder", "Folder of the distribution.")
parser:flag("-v --verbose", "Show the needed DLLs of all files.")
local args = parser:parse()

local root = args.folder:gsub("\\", "/"):gsub("/+$", "")
if lfs.attributes(root, "mode") ~= "directory" then
   print("FAILED: " .. args.folder .. " is not a folder")
   os.exit(1)
end

local files, skipped = {}, {}
for _, path in ipairs(findFiles(root, {})) do
   local relative = path:sub(#root + 2):lower()
   local isUserFile = relative:sub(1, #USER_FOLDER) == USER_FOLDER
   table.insert(isUserFile and skipped or files, path)
end
table.sort(files)
table.sort(skipped)
if #files == 0 then
   print("FAILED: no EXE and DLL files in " .. args.folder)
   os.exit(1)
end

local failed = 0
for _, path in ipairs(files) do
   local shown = path:sub(#root + 2)
   local ok, result = pcall(importedDlls, path)
   local problem
   if not ok then
      problem = "cannot be checked: " .. tostring(result)
   else
      local unexpected = unexpectedDlls(path, result)
      if #unexpected > 0 then
         problem = "needs " .. table.concat(unexpected, ", ")
      end
   end
   if problem then
      failed = failed + 1
      print("FAILED  " .. shown .. " " .. problem)
   elseif args.verbose then
      print("ok      " .. shown .. ": " .. table.concat(result, ", "))
   end
end

if #skipped > 0 then
   if args.verbose then
      for _, path in ipairs(skipped) do
         print("skipped " .. path:sub(#root + 2))
      end
   end
   print(("%d files in lib/3rdparty skipped, not part of the distribution")
      :format(#skipped))
end
print(("%d files checked, %d failed"):format(#files, failed))
os.exit(failed == 0 and 0 or 1)
