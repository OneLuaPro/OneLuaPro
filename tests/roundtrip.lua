-- roundtrip.lua
--
-- Round trip through the modules of OneLuaPro: a known packet of data
-- travels through many modules, and its content is checked at every station.
-- This shows whether the modules work together, in one process.
--
--   lua roundtrip.lua [-v] [--pass <file>] [--skip <station>]...
--                     [--rs232 <port> <port>] [--servers] [--cloud]
--
-- The lua.exe that runs the script decides which distribution is tested.
-- docs/roundtrip.md describes the stations and how to add one.
--
-- Exit code: 0 = the packet arrived undamaged, 1 = a station failed.

local argparse = require "argparse"

-- the stations in the order of the trip, files in roundtrip/stations
local STATIONS = {
   "settings", "instrument", "rs232", "evaluate", "repack", "sqlite",
   "duckdb", "postgres", "mariadb", "firebird", "oracle", "excel", "word",
   "seal", "file", "cloud", "unpack", "download", "goal",
}

local here = arg[0]:match("^(.*)[/\\]") or "."
package.path = package.path .. ";" .. here .. "/?.lua"
local compare = require "roundtrip.compare"
local known = require "roundtrip.packet"

local parser = argparse("roundtrip.lua",
   "Sends a known packet of data through the modules of OneLuaPro.")
parser:option("--pass", "File for the travel pass"
   .. " (default: olp-roundtrip.txt in the folder of TEMP).")
parser:option("--skip", "Leave out a station, can be repeated.")
   :argname "<station>":count "*":choices(STATIONS)
parser:option("--rs232", "Two serial ports that are connected with a null"
   .. " modem cable, for example COM3 COM4.")
   :argname "<port>":args(2)
parser:flag("--servers", "Visit the database servers whose environment"
   .. " variables are set.")
parser:flag("--cloud", "Travel through the cloud services whose environment"
   .. " variables are set.")
parser:flag("-v --verbose", "Show where an error was raised.")
local args = parser:parse()

local temp = (os.getenv("TEMP") or "."):gsub("\\", "/")
local passName = args.pass or temp .. "/olp-roundtrip.txt"
local pass = assert(io.open(passName, "w"))

-- part of the names of temporary files, keeps runs at the same time apart
local RUN = os.tmpname():match("[^/\\]+$")

-- Writes to the screen and to the travel pass. Everything is on the disk
-- before the next station starts, so a crash shows where it happened.
local function report(...)
   io.stdout:write(...)
   io.stdout:flush()
   pass:write(...)
   pass:flush()
end

-- The folder of the distribution with a separator at the end, found through
-- the entry for the folder of lua.exe in the C path.
local root = package.cpath:match("([^;]*[/\\])bin[/\\]loadall%.dll")
assert(root, "folder of lua.exe not found, is LUA_CPATH set?")

-- Raises an error if a module does not belong to the tested distribution.
local function checkOrigin(module)
   local path = package.searchpath(module, package.path)
      or package.searchpath(module, package.cpath)
   compare.check(path, "module " .. module .. " not found")
   compare.check(path:sub(1, #root):lower() == root:lower(),
                 "module " .. module .. " is loaded from " .. path)
end

-- Names and passwords that must not appear in the travel pass.
local secrets = {}

local function addSecret(value)
   if value == "" then return end
   -- also as a part of SQL or of a connection string
   for _, text in ipairs { value, (value:gsub("'", "''")),
                           (value:gsub("[\\']", "\\%0")) } do
      secrets[#secrets + 1] = text
   end
   table.sort(secrets, function(a, b) return #a > #b end)
end

local function mask(text)
   for _, secret in ipairs(secrets) do
      text = text:gsub(secret:gsub("%p", "%%%0"), "***")
   end
   return text
end

local function onError(err)
   if type(err) == "table" then return err end -- of trip:skip
   err = mask(tostring(err))
   return args.verbose and debug.traceback(err, 2) or err
end

-- One visit of a station. The station passes everything that goes from one
-- module to the next through handover(). With damageAt = n the n-th of these
-- values is damaged on the way.
local function visit(station, input, damageAt)
   local trip = {
      known = known, stations = STATIONS, folder = temp, root = root,
      ports = args.rs232, servers = args.servers,
      cloud = args.cloud,
      count = 0, damaged = nil, files = {}, notes = {},
   }
   function trip:handover(name, value, target)
      self.count = self.count + 1
      if self.count ~= damageAt then return value end
      local result = compare.damaged(value, target)
      self.damaged = name
      return result
   end
   -- Leaves the station, because it cannot run on this computer.
   function trip:skip(reason)
      error({ skipped = reason }, 0)
   end
   -- Adds a remark to the line of the station in the travel pass.
   function trip:note(text) self.notes[#self.notes + 1] = mask(text) end
   -- From now on this text appears as *** in all messages.
   function trip:secret(value) addSecret(value) end
   -- Returns the name of a temporary file, which is deleted after the visit.
   function trip:file(name)
      local path = ("%s/olp-roundtrip-%s-%s"):format(temp, RUN, name)
      os.remove(path)
      self.files[#self.files + 1] = path
      return path
   end
   -- Like handover, for the content of a file.
   function trip:handoverFile(name, path, target)
      local file = compare.check(io.open(path, "rb"))
      local content = file:read("a")
      file:close()
      local result = self:handover(name, content, target)
      if result == content then return end
      file = compare.check(io.open(path, "wb"))
      file:write(result)
      file:close()
   end

   local ok, result = xpcall(function()
      local output = station.run(input, trip)
      -- a sealed packet is different every time, its station checks it
      if station.output ~= "sealed" then
         compare.same("result", output, known[station.output])
      end
      return output
   end, onError)
   for _, path in ipairs(trip.files) do os.remove(path) end
   return ok, result, trip
end

-- The trial run: damages every handover once. Returns nil if the station
-- noticed every damage, otherwise a message.
local function tryDamages(station, input, count)
   -- A station that cannot run twice would fail in any case, and nobody
   -- would know whether it noticed the damage.
   local again, err = visit(station, input)
   if not again then
      return "second run: " .. tostring(type(err) == "table" and err.skipped
                                        or err)
   end

   local unnoticed = {}
   for i = 1, count do
      local ok, message, trip = visit(station, input, i)
      if not trip.damaged then
         return "trial run: " .. tostring(message)
      elseif ok or type(message) == "table" then
         unnoticed[#unnoticed + 1] = tostring(trip.damaged)
      end
   end
   if #unnoticed == 0 then return nil end
   return "damage not noticed: " .. table.concat(unnoticed, ", ")
end

local hasDistro, distro = pcall(require, "distro")
report(("Round trip, %s\n%s in %s\n\n"):format(
   os.date("%Y-%m-%d %H:%M:%S"),
   hasDistro and tostring(distro._VERSION) or _VERSION, root))

local cargo = {}
for form, value in pairs(known) do cargo[form] = value end
local failed, skipped = 0, 0
local leaveOut = {}
for _, name in ipairs(args.skip) do leaveOut[name] = true end

for number, name in ipairs(STATIONS) do
   report(("%2d %-12s"):format(number, name))
   local start = os.clock()
   local station = require("roundtrip.stations." .. name)
   local input = cargo[station.input]

   local ok, result, trip = pcall(function()
      for _, module in ipairs(station.modules) do checkOrigin(module) end
   end)
   if ok and leaveOut[name] then
      ok, result = false, { skipped = "--skip" }
   elseif ok then
      ok, result, trip = visit(station, input)
   end
   local seconds = os.clock() - start
   if ok then
      cargo[station.output] = result
      local problem = tryDamages(station, input, trip.count)
      if problem then ok, result = false, problem end
   end
   if station.finish then
      local finished, err = pcall(station.finish)
      if ok and not finished then ok, result = false, tostring(err) end
   end

   if ok then
      local notes = table.concat(trip.notes, ", ")
      report(("ok      %6.3f s  %d damages noticed  %s%s\n"):format(
         seconds, trip.count, table.concat(station.modules, ", "),
         notes ~= "" and " (" .. notes .. ")" or ""))
   else
      -- the trip goes on with the known packet
      cargo[station.output] = known[station.output]
      if type(result) == "table" then
         skipped = skipped + 1
         report("skipped ", result.skipped, "\n")
      else
         failed = failed + 1
         report("FAILED  ", result, "\n")
      end
   end
end

report(("\n%d stations, %d skipped, %d failed\n"):format(
   #STATIONS, skipped, failed))
pass:close()
print("Travel pass: " .. passName)
os.exit(failed == 0, true)
