-- Loads all modules of all packages, each package in a process of its own.
-- A module that needs the driver of another manufacturer has to say so if the
-- driver is missing.

local compare = require "roundtrip.compare"
local registry = require "modules.registry"
local check = compare.check

local DRIVERS = {
   luadaqmx = "NI-DAQmx driver not found",
   ["luasql.oci8"] = "Oracle Instant Client not found",
}

-- Loads the modules of one package.
local function load(test, wanted)
   local count, notes = 0, {}
   for _, package in ipairs(registry.packages(test)) do
      if package.name == wanted then
         for _, pattern in ipairs(package.modules) do
            for _, name in ipairs(registry.expand(test, pattern)) do
               test.checkOrigin(name)
               local ok, err = pcall(require, name)
               if ok then
                  count = count + 1
               else
                  err = tostring(err)
                  local known = DRIVERS[name]
                  check(known and err:find(known, 1, true),
                        name .. ": " .. err)
                  notes[#notes + 1] = known
               end
            end
         end
      end
   end
   return count .. " " .. table.concat(notes, ", ")
end

return {
   covers = {},

   run = function(test)
      if test.parameters[1] then return load(test, test.parameters[1]) end
      local modules, packages, notes, problems = 0, 0, {}, {}
      for _, package in ipairs(registry.packages(test)) do
         if #package.modules > 0 then
            local ok, text = test.child("loading", package.name)
            if ok then
               local count, note = text:match("^(%d+) (.*)$")
               modules = modules + tonumber(count)
               packages = packages + 1
               if note ~= "" then notes[#notes + 1] = note end
            else
               problems[#problems + 1] = package.name .. ": "
                  .. text:match("[^\r\n]*")
            end
         end
      end
      check(#problems == 0, table.concat(problems, "; "))
      return ("%d modules of %d packages%s"):format(modules, packages,
         #notes > 0 and " (" .. table.concat(notes, ", ") .. ")" or "")
   end,
}
