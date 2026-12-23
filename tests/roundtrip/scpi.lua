-- scpi.lua
--
-- The language of the simulated instrument: its commands, its answers and a
-- grammar (LPeg) that takes the answers apart. Used by the stations
-- "instrument" (TCP) and "rs232".

local scpi = {}

-- The instrument answers all commands except the last one.
scpi.COMMANDS = {
   "*IDN?", "SYST:NOTE?", "SYST:COMM?", "CAL:NUMB?", "MEAS:RAMP?",
   "MEAS:TONE?", "DATA:RAW?", "QUIT",
}

-- binary data as in IEEE 488.2: "#", number of digits, length, data
local function block(data)
   local length = tostring(#data)
   return "#" .. #length .. length .. data
end

local function list(values)
   local texts = {}
   for i, value in ipairs(values) do texts[i] = tostring(value) end
   return table.concat(texts, ",")
end

-- Returns the answers of an instrument with these readings, by command.
function scpi.answers(readings)
   return {
      ["*IDN?"] = ("OneLuaPro,%s,%d,1.0\n"):format(readings.device,
                                                   readings.serial),
      ["SYST:NOTE?"] = block(readings.note) .. "\n",
      ["SYST:COMM?"] = block(readings.comment) .. "\n",
      ["CAL:NUMB?"] = list(readings.numbers) .. "\n",
      ["MEAS:RAMP?"] = list(readings.ramp) .. "\n",
      ["MEAS:TONE?"] = list(readings.tone) .. "\n",
      ["DATA:RAW?"] = block(readings.raw) .. "\n",
   }
end

-- Is this the whole answer to one command?
function scpi.isComplete(text)
   if text:sub(1, 1) ~= "#" then return text:sub(-1) == "\n" end
   local digits = tonumber(text:sub(2, 2))
   local length = digits and tonumber(text:sub(3, 2 + digits))
   return length and #text == 3 + digits + length
end

-- Takes the answers to all commands apart. Returns nil if they do not fit
-- the grammar.
function scpi.parse(text)
   local lpeg = require "lpeg"
   local P, R, S, C, Ct, Cg = lpeg.P, lpeg.R, lpeg.S, lpeg.C, lpeg.Ct, lpeg.Cg

   local newline = P "\n"
   local digits = R "09" ^ 1
   local number = S "+-" ^ -1 * digits * (P "." * R "09" ^ 0) ^ -1
      * (S "eE" * S "+-" ^ -1 * digits) ^ -1 / tonumber
   local numbers = Ct(number * ("," * number) ^ 0)
   local field = C((1 - S ",\n") ^ 1)
   local data = lpeg.Cmt("#", function(subject, position)
      local digitCount = tonumber(subject:sub(position, position))
      if not digitCount then return nil end
      local start = position + 1 + digitCount
      local length = tonumber(subject:sub(position + 1, start - 1))
      if not length or start + length - 1 > #subject then return nil end
      return start + length, subject:sub(start, start + length - 1)
   end)
   local answers = Ct(
      "OneLuaPro," * Cg(field, "device")
      * "," * Cg(digits / tonumber, "serial") * ",1.0" * newline
      * Cg(data, "note") * newline
      * Cg(data, "comment") * newline
      * Cg(numbers, "numbers") * newline
      * Cg(numbers, "ramp") * newline
      * Cg(numbers, "tone") * newline
      * Cg(data, "raw") * newline) * -1
   return answers:match(text)
end

return scpi
