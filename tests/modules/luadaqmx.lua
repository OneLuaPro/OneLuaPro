-- Asks for a DAQ device that does not exist. Without the driver NI-DAQmx the
-- module cannot be loaded and has to say so.

local check = require("roundtrip.compare").check

return {
   covers = { "luadaqmx" },

   run = function(test)
      test.checkOrigin "luadaqmx"
      local ok, daq = pcall(require, "luadaqmx")
      if not ok then
         check(tostring(daq):find("NI-DAQmx driver not found", 1, true), daq)
         return "NI-DAQmx driver not found"
      end
      local value, err = daq.readDigitalLine("olpnone", 0, 0, 1.0)
      -- the manual says nil, version 0.1.3 returns false
      check(not value, "a missing device has the value " .. tostring(value))
      check(type(err) == "string" and err ~= "",
            "no message for a missing device")
      return ("NI-DAQmx %d.%d.%d, a missing device gives an error"):format(
         daq.getNIDAQVersion())
   end,
}
