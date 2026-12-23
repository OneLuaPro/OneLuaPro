-- The same instrument as in the station "instrument", but connected with
-- RS-232. It runs in a thread of its own (Lanes) and answers at one serial
-- port, the program asks at the other one. The two ports of the computer are
-- connected with a null modem cable.

local compare = require "roundtrip.compare"
local scpi = require "roundtrip.scpi"
local check = compare.check

local TIMEOUT = 10              -- s, for one command or answer

-- One round for each setting of the ports. All commands need about 0.5 s
-- with 115200 baud, so the slow round only has short ones.
local ROUNDS = {
   {
      settings = { baud = "_9600", data_bits = "_8", parity = "EVEN",
                   stop_bits = "_2", flow_control = "OFF" },
      commands = { "*IDN?", "SYST:NOTE?", "QUIT" },
   },
   {
      settings = { baud = "_115200", data_bits = "_8", parity = "NONE",
                   stop_bits = "_1", flow_control = "OFF" },
      commands = scpi.COMMANDS,
   },
}

local function open(name, settings)
   local rs232 = require "rs232"
   local port, err = rs232.port(name, settings):open()
   if not port then error(name .. ": " .. tostring(err), 0) end
   -- The port of the round before must not close this one when it is
   -- collected, as librs232 1.0.4 for Windows did.
   collectgarbage()
   local waiting, problem = port:in_queue()
   if not waiting then
      error(name .. ": closed by the garbage collector: "
            .. tostring(problem), 0)
   end
   return port
end

-- Closes the port when the returned value goes out of scope.
local function closer(port)
   return setmetatable({}, { __close = function() port:close() end })
end

local function send(port, data, timeout)
   while data ~= "" do
      local count, err = port:write(data, timeout * 1000)
      if not count then error("write: " .. tostring(err), 0) end
      if count == 0 then error("write: timeout", 0) end
      data = data:sub(count + 1)
   end
end

-- Throws away what arrives until the line is quiet for 0.1 s.
local function settle(port)
   for _ = 1, 20 do
      local data, err = port:read(256, 100)
      if data == "" and not err and port:in_queue() == 0 then return end
   end
   error("the line does not become quiet", 0)
end

-- Reads until isComplete(text) is true.
local function receive(port, isComplete, timeout)
   local text = ""
   local deadline = os.time() + timeout + 1
   while not isComplete(text) do
      if os.time() > deadline then
         error(text == "" and "read: nothing arrived, check the cable"
               or ("read: timeout after %d bytes"):format(#text), 0)
      end
      -- waits for the first byte, then takes everything that has arrived
      local data, err = port:read(1, 100)
      local waiting = not err and data ~= "" and port:in_queue() or 0
      if waiting > 0 then
         local more
         more, err = port:read(waiting, 100)
         data = data .. (more or "")
      end
      -- data can come together with an error, for example a framing error
      if err then error("read: " .. tostring(err), 0) end
      text = text .. data
   end
   return text
end

-- The instrument. This function runs in the thread. Both sides tell each
-- other through the linda when their port is open and when everything has
-- arrived, because some USB adapters lose data when a port is closed and send
-- stray bytes when it is opened.
local function instrument(linda, name, rounds, answers, timeout)
   local function isLine(text) return text:sub(-1) == "\n" end

   local function serve(round)
      local port = open(name, round.settings)
      local _ <close> = closer(port)
      linda:send("instrument", "open")
      if not linda:receive(timeout, "program") then return end
      settle(port)
      linda:send("instrument", "ready")
      while true do
         local command = receive(port, isLine, timeout):sub(1, -2)
         if command == "QUIT" then break end
         send(port, answers[command] or "ERROR\n", timeout)
      end
      linda:send("instrument", "done")
   end

   for _, round in ipairs(rounds) do
      local ok, err = pcall(serve, round)
      if not ok then
         linda:send("instrument", tostring(err))
         return false
      end
   end
   return true
end

-- Waits until the instrument reports this state.
local function expect(linda, state)
   local _, answer = linda:receive(TIMEOUT + 2, "instrument")
   if answer ~= state then
      error("instrument: " .. (answer or "timeout"), 0)
   end
end

-- Sends the commands of one round and returns all answers.
local function ask(linda, name, round)
   expect(linda, "open")
   local port = open(name, round.settings)
   local _ <close> = closer(port)
   linda:send("program", "open")
   settle(port)
   expect(linda, "ready")

   local answers = {}
   for _, command in ipairs(round.commands) do
      send(port, command .. "\n", TIMEOUT)
      if command ~= "QUIT" then
         answers[#answers + 1] = receive(port, scpi.isComplete, TIMEOUT)
      end
   end
   expect(linda, "done")
   return table.concat(answers)
end

return {
   modules = { "rs232", "lanes", "lpeg" },
   input = "readings",
   output = "readings",

   run = function(_, trip)
      if not trip.ports then trip:skip("no ports given with --rs232") end
      local lanes = require "lanes".configure()
      local known = scpi.answers(trip.known.readings)

      local linda = lanes.linda()
      local start = lanes.gen("*", { name = "rs232" }, instrument)
      local lane = start(linda, trip.ports[2], ROUNDS, known, TIMEOUT)

      local texts = {}
      for i, round in ipairs(ROUNDS) do
         local baud = round.settings.baud:sub(2)
         texts[i] = trip:handover(baud .. " baud",
                                  ask(linda, trip.ports[1], round))
      end
      local done, err = lane:join(TIMEOUT)
      check(done, "Lanes: " .. tostring(err))

      compare.same("answers of the first round", texts[1],
                   known["*IDN?"] .. known["SYST:NOTE?"])
      return check(scpi.parse(texts[2]),
                   "LPeg: the answers do not fit the grammar")
   end,
}
