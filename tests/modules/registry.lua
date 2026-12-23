-- registry.lua
--
-- Reads the packages with modules and programs (KIND COMPONENT) from the
-- package files of the superbuild, so that a new package is known at once.

local lfs = require "lfs"
local compare = require "roundtrip.compare"
local check = compare.check

local registry = {}

-- Returns a list of { name = <package>, modules = { <name for require> } }.
-- The list of modules is empty for programs and extensions. It can contain
-- patterns such as "pl.<module>".
function registry.packages(test)
   local folder = test.here .. "/../packages"
   local list = {}
   for file in lfs.dir(folder) do
      if file:find("%.cmake$") then
         local text = test.read(folder .. "/" .. file)
         text = ("\n" .. text):gsub("\n%s*#[^\n]*", "")
         for name, fields in text:gmatch("\nolp_package%((%S+)%s(.-)\nolp_") do
            list[#list + 1] = { name = name, fields = fields }
         end
         -- the last call has no other one behind it
         local name, fields = text:match(".*\nolp_package%((%S+)%s(.*)$")
         if name and not fields:find("\nolp_") then
            list[#list + 1] = { name = name, fields = fields }
         end
      end
   end
   local result = {}
   for _, package in ipairs(list) do
      if package.fields:find("KIND%s+COMPONENT") then
         local modules = {}
         local names = package.fields:match("REQUIRE%s+([^\r\n]*)")
         check(names, "no REQUIRE in the package " .. package.name)
         for module in names:gsub('["%)]', ""):gmatch("%S+") do
            if module ~= "NONE" then modules[#modules + 1] = module end
         end
         result[#result + 1] = { name = package.name, modules = modules }
      end
   end
   check(#result > 0, "no packages found in " .. folder)
   table.sort(result, function(a, b) return a.name < b.name end)
   return result
end

-- Returns the names of all modules that belong to a pattern such as
-- "pl.<module>", or the name itself if it is not a pattern.
function registry.expand(test, module)
   local prefix = module:match("^(.*)%.<%a+>$")
   if not prefix then return { module } end
   local version = _VERSION:match("[%d.]+$")
   local names, known = {}, {}
   for _, kind in ipairs { "share", "lib" } do
      local folder = ("%s%s/lua/%s/%s"):format(test.root, kind, version,
                                               prefix)
      if lfs.attributes(folder, "mode") == "directory" then
         for file in lfs.dir(folder) do
            local name = file:match("^(.*)%.lua$") or file:match("^(.*)%.dll$")
            if name and name ~= "init" and not known[name] then
               known[name] = true
               names[#names + 1] = prefix .. "." .. name
            end
         end
      end
   end
   check(#names > 0, "no modules found for " .. module)
   table.sort(names)
   return names
end

return registry
