-- office.lua
--
-- Starts a program of Microsoft Office through LuaCOM. The program is
-- invisible, stays open for all visits of a station and is closed by quit().

local compare = require "roundtrip.compare"

local office = {}

local running = {}

-- Returns the program, or leaves the station if it is not installed.
function office.start(trip, name)
   local luacom = require "luacom"
   local id = name .. ".Application"
   if not luacom.CLSIDfromProgID(id) then
      trip:skip("Microsoft " .. name .. " is not installed")
   end
   if not running[name] then
      local application, err = luacom.CreateObject(id)
      compare.check(application, "LuaCOM: " .. tostring(err))
      application.Visible = false
      running[name] = application
   end
   return running[name]
end

function office.quit(name)
   local application = running[name]
   if not application then return end
   running[name] = nil
   application:Quit()
   -- the process ends when the last reference is gone
   application = nil
   collectgarbage()
   collectgarbage()
end

-- Office wants names of files with backslashes.
function office.path(path)
   return (path:gsub("/", "\\"))
end

return office
