-- The measurement becomes the text of a Word document. The document is read
-- without Word: a .docx file is a ZIP archive with compressed XML files.

local compare = require "roundtrip.compare"
local office = require "roundtrip.office"
local check = compare.check

local WD_FORMAT_DOCX = 16

-- Returns the content of one file in a ZIP archive.
local function unzip(archive, wanted, trip)
   local zlib = require "zlib"
   -- the directory at the end of the archive has the sizes and positions
   local finish = check(archive:match ".*()PK\5\6", "no ZIP archive")
   local count, _, position = ("<I2I4I4"):unpack(archive, finish + 10)
   position = position + 1
   for _ = 1, count do
      local method, _, _, crc, size, _, nameSize, extraSize, commentSize,
         offset = ("<I2I2I2I4I4I4I2I2I2xxxxxxxxI4"):unpack(
            archive, position + 10)
      local name = archive:sub(position + 46, position + 45 + nameSize)
      if name == wanted then
         local localName, localExtra = ("<I2I2"):unpack(archive, offset + 27)
         local start = offset + 31 + localName + localExtra
         local data = archive:sub(start, start + size - 1)
         data = trip:handover("compressed " .. name, data)
         -- method 8 is deflate without a header, window size -15
         if method == 8 then data = zlib.inflate(-15)(data) end
         compare.same("CRC-32 of " .. name,
                      math.tointeger(zlib.crc32()(data)), crc)
         return data
      end
      position = position + 46 + nameSize + extraSize + commentSize
   end
   error("no " .. wanted .. " in the ZIP archive", 0)
end

local ENTITIES = {
   ["&lt;"] = "<", ["&gt;"] = ">", ["&quot;"] = '"', ["&apos;"] = "'",
   ["&amp;"] = "&",
}

-- Joins the text of all elements <w:t>. Word splits a text at any place, also
-- into pieces that are only a space, which Penlight would leave out.
local function textOf(xml)
   local parts = {}
   for part in xml:gmatch "<w:t%f[ >][^>]*>([^<]*)</w:t>" do
      parts[#parts + 1] = part
   end
   return (table.concat(parts):gsub("&%a+;", ENTITIES))
end

return {
   modules = { "luacom", "dkjson", "cjson", "openssl", "zlib" },
   input = "measurement",
   output = "measurement",

   run = function(measurement, trip)
      local word = office.start(trip, "Word")
      word.DisplayAlerts = 0
      local dkjson = require "dkjson"
      local cjson = require "cjson"
      local openssl = require "openssl"

      -- without line breaks and tabs, which Word has elements of its own for
      local content = {}
      for name, value in pairs(measurement) do content[name] = value end
      content.raw = openssl.base64(measurement.raw, true)
      local json = dkjson.encode(content)

      local path = trip:file "word.docx"
      local document = word.Documents:Add()
      do
         local guard <close> = setmetatable({}, { __close = function()
            document:Close(0)
         end })
         document.Content.NoProofing = -1
         document.Content.Text = trip:handover("text for Word", json,
                                               "Zeile 1")
         document:SaveAs(office.path(path), WD_FORMAT_DOCX)
      end

      local file = check(io.open(path, "rb"))
      local archive = file:read "a"
      file:close()
      local text = unzip(archive, "word/document.xml", trip)
      -- a number, because Word may split "Zeile 1" at the space
      text = trip:handover("XML of the document", text,
                           tostring(measurement.serial))
      local result = cjson.decode(textOf(text))
      result.raw = openssl.base64(result.raw, false)
      return result
   end,

   finish = function() office.quit "Word" end,
}
