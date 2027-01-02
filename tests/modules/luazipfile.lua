-- Packs a folder into a ZIP archive, looks into it and extracts it again.

local lfs = require "lfs"
local zlib = require "zlib"
local compare = require "roundtrip.compare"
local check = compare.check

-- the contents of the folder, all bytes and an empty file among them
local bytes = {}
for i = 0, 255 do bytes[i + 1] = string.char(i) end
local FILES = {
   ["Messung Ω.txt"] = ("21.5;22.0\r\n"):rep(5000),
   ["Größe/😀.bin"] = table.concat(bytes),
   ["Größe/empty"] = "",
}

return {
   covers = { "luazipfile" },

   run = function(test)
      local zipfile = test.load "luazipfile"
      local source, target = test.file "source", test.file "target"
      local archive = test.file "Archiv Ω.zip"
      check(lfs.mkdir(source))
      check(lfs.mkdir(source .. "/Größe"))
      for name, content in pairs(FILES) do
         test.file("source/" .. name, content)
      end

      check(zipfile.pack(archive, source))
      local z = check(zipfile.open(archive))
      local found = {}
      for entry in z:entries() do
         if not entry.isDir then
            local content = check(z:read(entry.name))
            found[entry.name] = content
            compare.same("checksum of " .. entry.name, entry.crc,
                         math.tointeger(zlib.crc32()(content)))
         end
      end
      check(z:close())
      compare.same("contents of the archive", found, FILES)
      check(lfs.attributes(archive, "size") < 5000, "nothing was compressed")

      check(zipfile.extract(archive, target))
      for name, content in pairs(FILES) do
         compare.same(name, test.read(target .. "/" .. name), content)
      end

      local ok, message = zipfile.extract(archive, target)
      compare.same("extract over existing files", ok, nil)
      check(message:find("already exists", 1, true),
            "unexpected message: " .. message)
      check(zipfile.extract(archive, target, { overwrite = true }))
      ok = pcall(zipfile.extract, archive, target, { overwrte = true })
      check(not ok, "a misspelled option is accepted")
      return zipfile._VERSION
   end,
}
