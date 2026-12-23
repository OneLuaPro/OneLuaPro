-- A simulated instrument runs in a thread of its own (Lanes) and answers
-- SCPI commands over TCP (LuaSocket). The readings are fetched over several
-- connections at the same time with another network module (luv), and the
-- answers are taken apart with a grammar (LPeg).

local compare = require "roundtrip.compare"
local scpi = require "roundtrip.scpi"
local check = compare.check

local TIMEOUT = 10              -- s

-- The instrument. This function runs in the thread and gets everything it
-- needs as arguments. It ends when all connections are closed.
local function instrument(linda, answers, connections, timeout)
   local socket = require "socket"

   local listener = assert(socket.bind("127.0.0.1", 0))
   local _, port = assert(listener:getsockname())
   linda:send("port", math.tointeger(tonumber(port)))

   local clients = {}
   local closed = 0
   local deadline = socket.gettime() + timeout
   while closed < connections do
      assert(socket.gettime() < deadline, "instrument: timeout")
      local waiting = { listener, table.unpack(clients) }
      for _, ready in ipairs((socket.select(waiting, nil, 0.1))) do
         if ready == listener then
            local client = assert(listener:accept())
            client:settimeout(timeout)
            clients[#clients + 1] = client
         else
            local command = ready:receive("*l")
            if command and command ~= "QUIT" then
               ready:send(answers[command] or "ERROR\n")
            else
               ready:close()
               closed = closed + 1
               for i = #clients, 1, -1 do
                  if clients[i] == ready then table.remove(clients, i) end
               end
            end
         end
      end
   end
   listener:close()
   return closed
end

-- Sends all commands over several connections at the same time and returns
-- the complete answer of each connection.
local function fetch(port, connections)
   local uv = require "luv"
   local answers, handles, problem = {}, {}, nil
   local open = connections

   local timer = uv.new_timer()
   local function finish()
      for _, handle in ipairs(handles) do
         if not handle:is_closing() then handle:close() end
      end
      if not timer:is_closing() then timer:close() end
   end
   timer:start(TIMEOUT * 1000, 0, function()
      problem = "luv: timeout"
      finish()
   end)

   for i = 1, connections do
      local parts = {}
      local handle = uv.new_tcp()
      handles[i] = handle
      local function fail(err)
         problem = "luv: " .. err
         finish()
      end
      handle:connect("127.0.0.1", port, function(err)
         if err then return fail(err) end
         handle:read_start(function(readErr, data)
            if readErr then return fail(readErr) end
            if data then
               parts[#parts + 1] = data
            else
               answers[i] = table.concat(parts)
               handle:close()
               open = open - 1
               if open == 0 then finish() end
            end
         end)
         handle:write(table.concat(scpi.COMMANDS, "\n") .. "\n")
      end)
   end
   uv.run()
   check(not problem, problem)
   return answers
end

-- Waits with two modules and measures the time with two others.
local function settle(seconds)
   local system = require "system"
   local lsleep = require "lsleep"
   local uv = require "luv"
   local waits = {
      ["lsleep.sleep"] = function() lsleep.sleep(seconds) end,
      ["lsleep.usleep"] = function() lsleep.usleep(seconds * 1000000) end,
      ["system.sleep"] = function() system.sleep(seconds) end,
   }
   for name, wait in pairs(waits) do
      local start, startUv = system.monotime(), uv.hrtime()
      wait()
      local elapsed = system.monotime() - start
      local elapsedUv = (uv.hrtime() - startUv) / 1e9
      -- the clocks of Windows only advance every 16 ms
      for _, time in ipairs { elapsed, elapsedUv } do
         check(time > seconds / 2 and time < seconds + 2,
               ("%s: waited %.3f s instead of %.3f s"):format(
                  name, time, seconds))
      end
   end
end

return {
   modules = { "lanes", "socket", "luv", "lpeg", "system", "lsleep" },
   input = "settings",
   output = "readings",

   run = function(settings, trip)
      local lanes = require "lanes".configure()
      local connections = settings.instrument.connections

      settle(settings.instrument.settle)

      local linda = lanes.linda()
      local start = lanes.gen("*", { name = "instrument" }, instrument)
      local lane = start(linda, scpi.answers(trip.known.readings), connections,
                         TIMEOUT)
      local _, port = linda:receive(TIMEOUT, "port")
      if not port then
         local _, err = lane:join(TIMEOUT)
         error("Lanes: the instrument did not start: " .. tostring(err), 0)
      end

      local answers = fetch(port, connections)
      local done, count = lane:join(TIMEOUT)
      check(done, "Lanes: " .. tostring(count))
      compare.same("closed connections", count, connections)

      local readings
      for i = 1, connections do
         local answer = trip:handover("connection " .. i, answers[i])
         readings = check(scpi.parse(answer),
                          "LPeg: the answers do not fit the grammar")
         compare.same("connection " .. i, readings, trip.known.readings)
      end
      compare.same("samples", #readings.tone, settings.instrument.samples)
      return readings
   end,
}
