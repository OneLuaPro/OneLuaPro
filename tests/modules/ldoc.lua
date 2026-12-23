-- ldoc.exe makes the documentation of a small module.

local compare = require "roundtrip.compare"
local check = compare.check

local SOURCE = [[
--- Messgeräte für die Größe Ω 😀.
-- @module instrument
local instrument = {}

--- Reads one value.
-- @tparam number channel number of the channel
-- @treturn number the value
function instrument.read(channel) return channel end

return instrument
]]

return {
   covers = { "ldoc" },

   run = function(test)
      local folder = test.file "doc Ω"
      local output, code = test.run("ldoc", "-d", folder,
                                    test.file("instrument.lua", SOURCE))
      compare.same("exit code of ldoc.exe", code, 0)
      local file = io.open(folder .. "/index.html", "rb")
      check(file, "no index.html: " .. output)
      local html = file:read("a")
      file:close()
      for _, text in ipairs { "Messgeräte für die Größe Ω 😀",
                              "number of the channel" } do
         check(html:find(text, 1, true), text .. " is not in index.html")
      end
      return "ldoc.exe makes a page"
   end,
}
