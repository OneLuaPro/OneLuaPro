-- Packs the measurement into three text formats. Each JSON text is read by
-- another module than the one that wrote it, the XML text by two modules.

local compare = require "roundtrip.compare"
local check = compare.check

-- Text formats cannot carry binary data, so it travels as Base64, written
-- by LuaSocket and read by lua-openssl.
local function withoutBinary(measurement)
   local mime = require "mime"
   local result = {}
   for key, value in pairs(measurement) do result[key] = value end
   result.raw = (mime.b64(measurement.raw))
   return result
end

local function withBinary(packed)
   local openssl = require "openssl"
   packed.raw = check(openssl.base64(packed.raw, false),
                      "lua-openssl: invalid Base64")
   return packed
end

-- XML has no data types, so each element names the type of its content.
local function toXml(xml, name, value)
   local kind = math.type(value) or type(value)
   local element = xml.new(tostring(name), { type = kind })
   if kind == "table" then
      if #value > 0 then
         for _, item in ipairs(value) do
            element:add_direct_child(toXml(xml, "item", item))
         end
      else
         for key, item in pairs(value) do
            element:add_direct_child(toXml(xml, key, item))
         end
      end
   else
      element:text(tostring(value))
   end
   return element
end

local function fromXml(element)
   local kind = element.attr.type
   if kind == "table" then
      local result = {}
      for child in element:childtags() do
         local key = child.tag == "item" and #result + 1 or child.tag
         result[key] = fromXml(child)
      end
      return result
   elseif kind == "integer" or kind == "float" then
      return tonumber(element:get_text())
   end
   return element:get_text()
end

-- The order of the elements is random, and not every character of these
-- formats matters. The trial run therefore damages this part of the note.
local TARGET = "Zeile 1"

return {
   modules = {
      "cjson", "dkjson", "lyaml", "lxp.lom", "pl.xml", "mime", "openssl",
   },
   input = "measurement",
   output = "measurement",

   run = function(measurement, trip)
      local cjson = require "cjson"
      local dkjson = require "dkjson"
      local lyaml = require "lyaml"
      local xml = require "pl.xml"
      local known = trip.known.measurement

      -- cjson writes 14 digits and no ".0"
      local text = cjson.encode(withoutBinary(measurement))
      text = trip:handover("JSON of cjson", text, TARGET)
      local value, _, err = dkjson.decode(text)
      check(value, "dkjson: " .. tostring(err))
      compare.same("cjson to dkjson", withBinary(value), known, { digits = 14 })

      text = dkjson.encode(withoutBinary(measurement))
      text = trip:handover("JSON of dkjson", text, TARGET)
      value = withBinary(cjson.decode(text))
      compare.same("dkjson to cjson", value, known)

      text = lyaml.dump { withoutBinary(value) }
      text = trip:handover("YAML", text, TARGET)
      value = withBinary(lyaml.load(text))
      compare.same("lyaml", value, known)

      text = xml.tostring(toXml(xml, "measurement", withoutBinary(value)))
      -- Penlight reads XML with LuaExpat, and with true as third parameter
      -- with a parser of its own
      local document = trip:handover("XML for LuaExpat", text, TARGET)
      value = withBinary(fromXml(check(xml.parse(document))))
      compare.same("LuaExpat", value, known)

      text = trip:handover("XML for Penlight", text, TARGET)
      return withBinary(fromXml(xml.parse(text, false, true)))
   end,
}
