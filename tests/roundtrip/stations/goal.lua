-- The packet has arrived. Penlight compares it with the original, and the
-- stamps of the travel pass are announced as events (mediator), put into
-- words (say) and colored (lua-term).

local compare = require "roundtrip.compare"
local check = compare.check

return {
   modules = { "pl.tablex", "mediator", "say", "term" },
   input = "measurement",
   output = "measurement",

   run = function(measurement, trip)
      local tablex = require "pl.tablex"
      local mediator = require "mediator"()
      local say = require "say"
      local colors = require "term".colors

      local arrived = trip:handover("packet", measurement)
      check(tablex.deepcompare(arrived, trip.known.measurement),
            "Penlight: the packet differs from the original")
      local damaged = compare.damaged(trip.known.measurement)
      check(not tablex.deepcompare(arrived, damaged),
            "Penlight: a damaged packet is not noticed")

      say:set_namespace("en")
      say:set("roundtrip.stamp", "%s passed station %s")
      local lines = {}
      mediator:subscribe({ "roundtrip", "stamp" }, function(number, station)
         local text = say("roundtrip.stamp", { "packet " .. number, station })
         lines[#lines + 1] = colors.green(text)
      end)
      for number, station in ipairs(trip.stations) do
         mediator:publish({ "roundtrip", "stamp" }, number, station)
      end

      local expected = {}
      for number, station in ipairs(trip.stations) do
         expected[number] = ("\27[32mpacket %d passed station %s\27[0m")
            :format(number, station)
      end
      compare.same("stamps", trip:handover("stamps", lines), expected)
      return arrived
   end,
}
