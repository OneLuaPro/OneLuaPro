-- Writes the settings of the instrument to an INI text and reads them back.
-- The name of the instrument is checked character by character.

local compare = require "roundtrip.compare"

return {
   modules = { "inifile", "lua-utf8" },
   input = "settings",
   output = "settings",

   run = function(settings, trip)
      local inifile = require "inifile"
      local luautf8 = require "lua-utf8"

      local text = inifile.save("settings", settings, "memory")
      text = trip:handover("INI text", text, "Messger")
      local parsed, errors = inifile.parse(text, "memory")
      compare.same("errors of inifile", errors, {})

      -- the parser adds a metatable, continue with plain tables
      local name = trip:handover("name", parsed.instrument.name)
      compare.same("lua-utf8 len", luautf8.len(name), 13)
      compare.same("lua-utf8 upper", luautf8.upper(name), "MESSGERÄT Ω 😀")
      compare.same("lua-utf8 reverse", luautf8.reverse(name),
                   "😀 Ω täregsseM")
      return parsed
   end,
}
