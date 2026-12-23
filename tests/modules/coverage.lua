-- Is every package used by a test? Each package with modules or programs
-- must appear in the round trip or in the list "covers" of a file here.

local lfs = require "lfs"
local compare = require "roundtrip.compare"
local registry = require "modules.registry"
local check = compare.check

-- used by the scripts themselves
local USED = { argparse = "argparse" }

-- Calls action with the table of every file in a folder.
local function eachFile(folder, prefix, action)
   for file in lfs.dir(folder) do
      local name = file:match("^(.*)%.lua$")
      if name then action(require(prefix .. name)) end
   end
end

return {
   covers = {},

   run = function(test)
      local tested = {}
      for name in pairs(USED) do tested[name] = true end
      eachFile(test.here .. "/modules", "modules.", function(content)
         for _, name in ipairs(content.covers or {}) do tested[name] = true end
      end)
      local modules = {}
      eachFile(test.here .. "/roundtrip/stations", "roundtrip.stations.",
         function(station)
            for _, name in ipairs(station.modules) do modules[name] = true end
         end)

      local missing, count = {}, 0
      for _, package in ipairs(registry.packages(test)) do
         local found = tested[package.name]
         tested[package.name] = nil
         for _, pattern in ipairs(package.modules) do
            for _, name in ipairs(registry.expand(test, pattern)) do
               found = found or modules[name]
            end
         end
         if not found then missing[#missing + 1] = package.name end
         count = count + 1
      end
      check(#missing == 0, "no test for " .. table.concat(missing, ", "))
      local unknown = next(tested)
      check(not unknown, "unknown package " .. tostring(unknown))
      return count .. " packages, each with a test"
   end,
}
