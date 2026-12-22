-- roundtrip.lua
--
-- Round trip through the modules of OneLuaPro: a known packet of data
-- travels through many modules, and its content is checked at every station.
-- This shows whether the modules work together, in one process.
--
--   lua roundtrip.lua [-v] [--pass <file>]
--
-- The lua.exe that runs the script decides which distribution is tested.
-- docs/roundtrip.md describes the stations and how to add one.
--
-- Exit code: 0 = the packet arrived undamaged, 1 = a station failed.

local argparse = require "argparse"

-- the stations in the order of the trip, files in roundtrip/stations
local STATIONS = {
   "settings", "instrument", "evaluate", "repack", "seal", "file", "unpack",
   "goal",
}

local here = arg[0]:match("^(.*)[/\\]") or "."
package.path = package.path .. ";" .. here .. "/?.lua"
local compare = require "roundtrip.compare"
local known = require "roundtrip.packet"

local parser = argparse("roundtrip.lua",
   "Sends a known packet of data through the modules of OneLuaPro.")
parser:option("--pass", "File for the travel pass"
   .. " (default: olp-roundtrip.txt in the folder of TEMP).")
parser:flag("-v --verbose", "Show where an error was raised.")
local args = parser:parse()

local temp = (os.getenv("TEMP") or "."):gsub("\\", "/")
local passName = args.pass or temp .. "/olp-roundtrip.txt"
local pass = assert(io.open(passName, "w"))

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

local function onError(err)
   return args.verbose and debug.traceback(tostring(err), 2) or tostring(err)
end

-- One visit of a station. The station passes everything that goes from one
-- module to the next through handover(). With damageAt = n the n-th of these
-- values is damaged on the way.
local function visit(station, input, damageAt)
   local trip = {
      known = known, stations = STATIONS, folder = temp,
      count = 0, damaged = nil,
   }
   function trip:handover(name, value, target)
      self.count = self.count + 1
      if self.count ~= damageAt then return value end
      self.damaged = name
      return compare.damaged(value, target)
   end
   local ok, result = xpcall(function()
      local output = station.run(input, trip)
      -- a sealed packet is different every time, its station checks it
      if station.output ~= "sealed" then
         compare.same("result", output, known[station.output])
      end
      return output
   end, onError)
   return ok, result, trip
end

-- The trial run: damages every handover once. Returns nil if the station
-- noticed every damage, otherwise a message.
local function tryDamages(station, input, count)
   -- A station that cannot run twice would fail in any case, and nobody
   -- would know whether it noticed the damage.
   local again, err = visit(station, input)
   if not again then return "second run: " .. tostring(err) end

   local unnoticed = {}
   for i = 1, count do
      local ok, _, trip = visit(station, input, i)
      if ok then unnoticed[#unnoticed + 1] = tostring(trip.damaged) end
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
local failed = 0

for number, name in ipairs(STATIONS) do
   report(("%2d %-12s"):format(number, name))
   local start = os.clock()
   local station = require("roundtrip.stations." .. name)
   local input = cargo[station.input]

   local ok, result, trip = pcall(function()
      for _, module in ipairs(station.modules) do checkOrigin(module) end
   end)
   if ok then ok, result, trip = visit(station, input) end
   local seconds = os.clock() - start
   if ok then
      cargo[station.output] = result
      local problem = tryDamages(station, input, trip.count)
      if problem then ok, result = false, problem end
   end

   if ok then
      report(("ok      %6.3f s  %d damages noticed  %s\n"):format(
         seconds, trip.count, table.concat(station.modules, ", ")))
   else
      -- the trip goes on with the known packet
      failed = failed + 1
      cargo[station.output] = known[station.output]
      report("FAILED  ", result, "\n")
   end
end

report(("\n%d stations, %d failed\n"):format(#STATIONS, failed))
pass:close()
print("Travel pass: " .. passName)
os.exit(failed == 0, true)
