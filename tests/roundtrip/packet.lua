-- packet.lua
--
-- The packet of the round trip in all its forms. Every station gets one of
-- these forms and has to deliver one of them, so the right result is known
-- everywhere:
--
--   settings      settings of the simulated instrument
--   readings      what the instrument delivers
--   measurement   the readings with their evaluation
--   sealed        the measurement as JSON, compressed and encrypted
--
-- The values are chosen to be difficult: umlauts and emojis, an empty text,
-- integers beyond 2^53, 1 beside 1.0, numbers with 17 digits, binary data.

local DEVICE = "Messgerät Ω 😀"
local SAMPLES = 200
local INTERVAL = 0.001          -- s

local function copy(value)
   if type(value) ~= "table" then return value end
   local result = {}
   for key, item in pairs(value) do result[key] = copy(item) end
   return result
end

-- All 256 bytes, among them the zero byte and line ends.
local bytes = {}
for i = 0, 255 do bytes[i + 1] = string.char(i) end

-- The ramp is a parabola with exact binary fractions, the tone a sine of
-- 50 Hz. The tone is rounded, because the last digits of math.sin depend on
-- the C library.
local ramp, tone = {}, {}
for i = 0, SAMPLES - 1 do
   ramp[i + 1] = 0.5 + i / 64 + i * i / 4096
   local value = 0.25 + 1.5 * math.sin(2 * math.pi * 50 * i * INTERVAL + 0.5)
   tone[i + 1] = tonumber(("%.6f"):format(value))
end

local packet = {}

packet.settings = {
   instrument = {
      name = DEVICE,
      samples = SAMPLES,
      interval = INTERVAL,
      settle = 0.05,            -- s, waiting time before the measurement
      connections = 4,          -- simultaneous connections
      binary = true,
   },
}

packet.readings = {
   device = DEVICE,
   serial = 9007199254740993,   -- 2^53 + 1, does not fit into a float
   comment = "",
   note = "Zeile 1\nZeile 2\t\"quoted\" 'single' \\ <&> % 😀",
   raw = table.concat(bytes),
   numbers = { 1, 1.0, -9007199254740993, 0.1 + 0.2, 1e-300, -2.5 },
   ramp = ramp,
   tone = tone,
}

packet.measurement = copy(packet.readings)
packet.measurement.evaluation = {
   frequency = 50.0,            -- Hz
   amplitude = 1.5,
   phase = 0.5,
   offset = 0.25,
   slope = 0.0640,              -- of the ramp at sample 100, per sample
}

packet.sealed = require "roundtrip.sealed"

return packet
