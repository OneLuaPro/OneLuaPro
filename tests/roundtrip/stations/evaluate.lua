-- Smooths the ramp and determines frequency, amplitude and phase of the tone.
-- The results are known from mathematics: a Savitzky-Golay filter of second
-- order does not change a parabola, and the tone is a pure sine.

local compare = require "roundtrip.compare"

local HALF_WINDOW = 5
local SAMPLE = 100              -- position of the slope

local function round(value, digits)
   return tonumber(("%." .. digits .. "f"):format(value))
end

-- Discrete Fourier transform for one frequency.
local function transform(complex, values, index)
   local sum = complex.new(0, 0)
   local step = -2 * math.pi * index / #values
   for i, value in ipairs(values) do
      sum = sum + complex.exp(complex.I * (step * (i - 1))) * value
   end
   return sum
end

return {
   modules = { "luaSGF", "lcomplex" },
   input = "readings",
   output = "measurement",

   run = function(readings, trip)
      local sgf = require "luaSGF"
      local complex = require "lcomplex"
      local interval = trip.known.settings.instrument.interval

      local ramp = trip:handover("ramp", readings.ramp)
      local smooth = sgf.new { half_window = HALF_WINDOW, poly_order = 2 }
      -- luaSGF calculates with single precision
      compare.same("smoothed ramp", smooth:apply(ramp),
                   trip.known.readings.ramp, { tolerance = 1e-4 })
      local derive = sgf.new { half_window = HALF_WINDOW, poly_order = 2,
                               derivative = 1 }
      local slopes = derive:apply(ramp)
      local knownSlopes = {}
      for i = 1, #ramp do knownSlopes[i] = 1 / 64 + (i - 1) / 2048 end
      compare.same("slope of the ramp", slopes, knownSlopes,
                   { tolerance = 1e-4 })

      local tone = trip:handover("tone", readings.tone)
      local count = #tone
      local best, bestSum = 0, complex.new(0, 0)
      for index = 1, count // 2 - 1 do
         local sum = transform(complex, tone, index)
         if complex.abs(sum) > complex.abs(bestSum) then
            best, bestSum = index, sum
         end
      end

      local measurement = {}
      for key, value in pairs(readings) do measurement[key] = value end
      measurement.evaluation = {
         frequency = round(best / (count * interval), 3),
         amplitude = round(2 * complex.abs(bestSum) / count, 5),
         -- a sine is a cosine shifted by a quarter of a period
         phase = round(complex.arg(bestSum) + math.pi / 2, 5),
         offset = round(complex.real(transform(complex, tone, 0)) / count, 5),
         slope = round(slopes[SAMPLE], 4),
      }
      return measurement
   end,
}
