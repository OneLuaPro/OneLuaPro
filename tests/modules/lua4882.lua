-- Asks for a GPIB device that does not exist. This gives an error message,
-- with and without the driver NI-488.2.

local compare = require "roundtrip.compare"
local check = compare.check

return {
   covers = { "lua4882" },

   run = function(test)
      local gpib = test.load "lua4882"
      local handle, err = gpib.ibfind("olpnone")
      compare.same("handle of a missing device", handle, nil)
      check(tostring(err):find("^E%u+:"),
            "unexpected message: " .. tostring(err))
      return "a missing device gives " .. err
   end,
}
