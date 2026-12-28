-- Pings this computer and a name that does not exist.

local compare = require "roundtrip.compare"
local check = compare.check

return {
   covers = { "luaping" },

   run = function(test)
      local luaping = test.load "luaping"
      luaping.settimeout(2000)
      compare.same("timeout", math.tointeger(luaping.timeout()), 2000)
      local ok, err, ms = luaping.ping("127.0.0.1")
      check(ok, "127.0.0.1: " .. tostring(err))
      compare.same("type of the round trip time", math.type(ms), "integer")
      ok, err = luaping.ping("name.invalid", 100)
      compare.same("ping to name.invalid", ok, false)
      compare.same("type of the message", type(err), "string")
      return "127.0.0.1 answers"
   end,
}
