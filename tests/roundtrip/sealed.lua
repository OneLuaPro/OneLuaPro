-- sealed.lua
--
-- The known measurement in sealed form. It was not made with modules of
-- OneLuaPro but with Python (json, zlib, hashlib, base64) and the program
-- openssl, so it is an independent witness for the station "unpack":
--
--   text = json.dumps(measurement, sort_keys=True, separators=(",", ":"))
--   openssl enc -aes-256-cbc -K <key> -iv <iv>      with zlib.compress(text, 9)
--
-- "raw" in the measurement is Base64. If packet.lua changes, this packet has
-- to be made again.

local function fromHex(text)
   return (text:gsub("%x%x", function(byte)
      return string.char(tonumber(byte, 16))
   end))
end

local function fromBase64(text)
   local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
      .. "0123456789+/"
   local bits, count, bytes = 0, 0, {}
   for character in text:gmatch("[%w+/]") do
      bits = bits << 6 | alphabet:find(character, 1, true) - 1
      count = count + 6
      if count >= 8 then
         count = count - 8
         bytes[#bytes + 1] = string.char(bits >> count)
         bits = bits & (1 << count) - 1
      end
   end
   return table.concat(bytes)
end

return {
   key = fromHex("7ddc7926352228fc3a1ef5921670fb26"
                 .. "bd8e8d953dcdd2f932ba0d2614a43d3e"),
   iv = fromHex "624137933355fe3c0b5fce1a90019fa9",
   sha256 = "ad972290df47efbed6cff863ae7faac5"
      .. "896b7249098b5cf403f6cfb82182ac20",
   crc32c = 0xC9DB94AB,
   data = fromBase64 [[
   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
   ]],
}
