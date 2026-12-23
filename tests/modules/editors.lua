-- ZeroBrane Studio and the extensions for VS Code. They are not started; the
-- files must be there and complete.

local lfs = require "lfs"
local compare = require "roundtrip.compare"
local check = compare.check

local EXTENSIONS = { "local%-lua%-debugger", "lua%-language%-server" }

-- Compiles all Lua files of a folder and returns their number.
local function compileAll(folder)
   local count = 0
   for name in lfs.dir(folder) do
      local path = folder .. "/" .. name
      if name ~= "." and name ~= ".." then
         if lfs.attributes(path, "mode") == "directory" then
            count = count + compileAll(path)
         elseif name:find("%.lua$") then
            check(loadfile(path))
            count = count + 1
         end
      end
   end
   return count
end

return {
   covers = { "ZeroBraneStudio", "local-lua-debugger-vscode",
              "vscode-lua-cmake" },

   run = function(test)
      local studio = test.root .. "opt/ZeroBraneStudio"
      compare.same("start of zbstudio.exe",
                   test.read(studio .. "/zbstudio.exe"):sub(1, 2), "MZ")
      local count = compileAll(studio .. "/src")
      check(count > 0, "no Lua files in " .. studio)

      local found = {}
      local folder = test.root .. "opt/vscode"
      for name in lfs.dir(folder) do
         for _, pattern in ipairs(EXTENSIONS) do
            if name:find(pattern) and name:find("%.vsix$") then
               found[pattern] = true
               -- a ZIP archive, its list of files is at the end
               local content = test.read(folder .. "/" .. name)
               compare.same("start of " .. name, content:sub(1, 4), "PK\3\4")
               local position = content:find("PK\5\6", -65557, true)
               check(position, name .. " is not complete")
               local size, start = string.unpack("<I4I4", content,
                                                 position + 12)
               check(content:sub(start + 1, start + size)
                     :find("extension/package.json", 1, true),
                     name .. " contains no extension")
            end
         end
      end
      for _, pattern in ipairs(EXTENSIONS) do
         check(found[pattern], "extension " .. pattern:gsub("%%", "")
               .. " not found")
      end
      return count .. " files of ZeroBrane Studio, 2 extensions"
   end,
}
