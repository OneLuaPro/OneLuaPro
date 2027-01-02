-- modules.lua
--
-- Short tests of the modules and programs that the round trip does not
-- visit, and a check that no package of the distribution was forgotten.
--
--   lua modules.lua [-v] [<test>]...
--
-- The lua.exe that runs the script decides which distribution is tested.
-- Every test runs in a process of its own, so a crash fails only one test.
-- docs/modules.md describes the tests and how to add one.
--
-- Exit code: 0 = all tests passed, 1 = at least one test failed.

local argparse = require "argparse"
local lfs = require "lfs"

-- the tests in their order, files in the folder modules
local TESTS = {
   "coverage", "loading", "lua", "luacheck", "ldoc", "busted", "luassert",
   "lunit", "cliargs", "luazipfile", "distro", "wxlua", "luaping", "moonusb",
   "lua4882", "luadaqmx", "editors",
}

local here = arg[0]:match("^(.*)[/\\]") or "."
package.path = package.path .. ";" .. here .. "/?.lua"
local compare = require "roundtrip.compare"
local check = compare.check

local parser = argparse("modules.lua",
   "Tests the modules and programs that the round trip does not visit.")
parser:argument("test", "Run only these tests."):args("*"):choices(TESTS)
parser:option("--child", "Used by the script itself."):args("+"):hidden(true)
parser:flag("-v --verbose", "Show the output of a failed test.")
local args = parser:parse()

-- The folder of the distribution with a separator at the end, found through
-- the entry for the folder of lua.exe in the C path.
local root = package.cpath:match("([^;]*[/\\])bin[/\\]loadall%.dll")
assert(root, "folder of lua.exe not found, is LUA_CPATH set?")

-- the last line of a test that has reached its end
local DONE = "test finished: "

-- Runs a program of the distribution, waits for it and returns everything it
-- wrote and its exit code.
local function runProgram(name, ...)
   local parts = { root .. "bin/" .. name .. ".exe", ... }
   for i, part in ipairs(parts) do parts[i] = '"' .. part .. '"' end
   -- cmd.exe removes the outer quotation marks
   local pipe = check(io.popen('"' .. table.concat(parts, " ") .. ' 2>&1"'))
   local output = pipe:read("a")
   local _, _, code = pipe:close()
   return output, code
end

local function removeFolder(path)
   for name in lfs.dir(path) do
      if name ~= "." and name ~= ".." then
         local entry = path .. "/" .. name
         if lfs.attributes(entry, "mode") == "directory" then
            removeFolder(entry)
         else
            os.remove(entry)
         end
      end
   end
   lfs.rmdir(path)
end

-- What a test gets.
local function newContext(parameters)
   local test = { root = root, here = here, parameters = parameters }

   -- Raises an error if a module does not belong to the tested distribution.
   function test.checkOrigin(module)
      local path = package.searchpath(module, package.path)
         or package.searchpath(module, package.cpath)
         -- a.b can also be in the DLL of a
         or package.searchpath(module:match("^[^.]*"), package.cpath)
      check(path, "module " .. module .. " not found")
      check(path:sub(1, #root):lower() == root:lower(),
            "module " .. module .. " is loaded from " .. path)
   end

   -- Like require, for the modules under test.
   function test.load(module)
      test.checkOrigin(module)
      return require(module)
   end

   test.run = runProgram

   -- Runs a test in a new process with a temporary folder of its own, which
   -- is also removed after a crash. Returns true and the result of the test,
   -- or nil and the reason.
   function test.child(name, ...)
      local folder = ("%s/olp-modules-Größe-%s"):format(
         (os.getenv("TEMP") or "."):gsub("\\", "/"),
         os.tmpname():match("[^/\\]+$"))
      check(lfs.mkdir(folder))
      local output, code = runProgram("lua", arg[0], "--child", name, folder,
                                      ...)
      removeFolder(folder)
      local note = output:match("\n" .. DONE .. "([^\r\n]*)%s*$")
      if note and code == 0 then return true, note end
      output = output:match("^%s*(.-)%s*$")
      if output == "" then output = "no message" end
      -- an exception of Windows such as 0xC0000005
      if code ~= 1 then
         output = ("exit code 0x%X: %s"):format(code & 0xFFFFFFFF, output)
      end
      return nil, output
   end

   -- Creates a file in the temporary folder of the test and returns its
   -- path. Without content only the path is returned.
   function test.file(name, content)
      local path = test.folder .. "/" .. name
      if content then
         local file = check(io.open(path, "wb"))
         check(file:write(content))
         file:close()
      end
      return path
   end

   function test.read(path)
      local file = check(io.open(path, "rb"))
      local content = file:read("a")
      file:close()
      return content
   end
   return test
end

-- In the child process: runs one test. Its message is the output of the
-- process.
if args.child then
   local name = table.remove(args.child, 1)
   local folder = table.remove(args.child, 1)
   local test = newContext(args.child)
   test.folder = folder
   local ok, result = pcall(function()
      return require("modules." .. name).run(test)
   end)
   if not ok then
      io.stderr:write(tostring(result), "\n")
      os.exit(1)
   end
   io.stdout:write("\n", DONE, result or "", "\n")
   io.stdout:flush()
   os.exit(0, true)
end

local hasDistro, distro = pcall(require, "distro")
print(("Modules, %s\n%s in %s\n"):format(os.date("%Y-%m-%d %H:%M:%S"),
   hasDistro and tostring(distro._VERSION) or _VERSION, root))

local test = newContext()
local failed = 0
local names = #args.test > 0 and args.test or TESTS
for number, name in ipairs(names) do
   io.stdout:write(("%2d %-12s"):format(number, name))
   io.stdout:flush()
   local start = os.clock()
   local ok, text = test.child(name)
   if ok then
      print(("ok      %6.3f s  %s"):format(os.clock() - start, text))
   else
      failed = failed + 1
      print("FAILED  " .. (args.verbose and text or text:match("[^\r\n]*")))
   end
end
print(("\n%d tests, %d failed"):format(#names, failed))
os.exit(failed == 0, true)
