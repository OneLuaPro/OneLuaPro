-- Stores the sealed packet in a file, finds it again and reads it
-- asynchronously. Three modules have to agree on the name of the file, which
-- contains umlauts and an emoji: io, LuaFileSystem and luv.

local compare = require "roundtrip.compare"
local check = compare.check

local NAME = "Meßreihe Ω 😀.bin"

-- Reads a file with the event loop of luv.
local function readAsync(path)
   local uv = require "luv"
   local data, problem
   uv.fs_open(path, "r", 438, function(openErr, file)
      if openErr then problem = openErr return end
      uv.fs_fstat(file, function(statErr, stat)
         if statErr then problem = statErr return end
         uv.fs_read(file, stat.size, 0, function(readErr, content)
            data, problem = content, readErr
            uv.fs_close(file, function() end)
         end)
      end)
   end)
   uv.run()
   return check(data, "luv: " .. tostring(problem))
end

return {
   modules = { "lfs", "luv", "luacrc32c" },
   input = "sealed",
   output = "sealed",

   run = function(sealed, trip)
      local lfs = require "lfs"
      local crc32c = require "luacrc32c"

      -- the process id keeps two runs at the same time apart
      local folder = ("%s/olp-roundtrip-Größe-%d"):format(
         trip.folder, require "luv".os_getpid())
      check(lfs.mkdir(folder))
      local path = folder .. "/" .. NAME
      -- remove the file and the folder at the end, also after an error
      local cleanup <close> = setmetatable({}, { __close = function()
         os.remove(path)
         lfs.rmdir(folder)
      end })

      local file = check(io.open(path, "wb"))
      check(file:write(trip:handover("data for the file", sealed.data)))
      file:close()

      local names = {}
      for name in lfs.dir(folder) do
         if name ~= "." and name ~= ".." then names[#names + 1] = name end
      end
      compare.same("files found by LuaFileSystem", names, { NAME })
      compare.same("size in LuaFileSystem", lfs.attributes(path, "size"),
                   #sealed.data)

      local found = trip:handover("name of the file", names[1])
      local data = readAsync(folder .. "/" .. found)
      data = trip:handover("data from the file", data)
      compare.same("CRC-32C", math.tointeger(crc32c.value(data)),
                   sealed.crc32c)

      local result = {}
      for key, value in pairs(sealed) do result[key] = value end
      result.data = data
      return result
   end,
}
