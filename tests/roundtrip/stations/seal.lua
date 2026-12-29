-- Packs the measurement as JSON, compresses and encrypts it. The checksums
-- and the encryption are first compared with published reference values.

local compare = require "roundtrip.compare"
local check = compare.check

local function fromHex(text)
   return (text:gsub("%x%x", function(byte)
      return string.char(tonumber(byte, 16))
   end))
end

local function checkReferences(openssl, zlib, crc32c)
   -- check value of the catalogue of CRC algorithms, for all CRCs
   compare.same("CRC-32", math.tointeger(zlib.crc32()("123456789")),
                0xCBF43926)
   compare.same("CRC-32C", math.tointeger(crc32c.value("123456789")),
                0xE3069283)
   -- the order in which a table was filled must not matter
   compare.same("CRC-32C of a table",
                crc32c.value(1, { [3] = 0x63, [2] = 0x62, [1] = 0x61 }),
                crc32c.value("abc"))
   -- FIPS 180-4, example "abc"
   compare.same("SHA-256", openssl.digest.digest("sha256", "abc"),
      "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
   -- NIST SP 800-38A, F.2.5 CBC-AES256.Encrypt, first block
   local cipher = openssl.cipher.encrypt("aes-256-cbc",
      fromHex "6bc1bee22e409f96e93d7e117393172a",
      fromHex("603deb1015ca71be2b73aef0857d7781"
              .. "1f352c073b6108d72d9810a30914dff4"),
      fromHex "000102030405060708090a0b0c0d0e0f")
   compare.same("AES-256-CBC", cipher:sub(1, 16),
                fromHex "f58c4c04d6e5f1ba779eabfb5f7bfbd6")
end

-- CRC-32 with a function of Windows, called through lua-ffi. A function can
-- be declared only once.
local declared = false
local function windowsCrc32(data)
   local ffi = require "ffi"
   if not declared then
      ffi.cdef [[
         uint32_t RtlComputeCrc32(uint32_t initial, const char *data,
                                  int32_t length);
      ]]
      declared = true
   end
   return math.tointeger(ffi.load("ntdll").RtlComputeCrc32(0, data, #data))
end

return {
   modules = { "dkjson", "mime", "zlib", "openssl", "luacrc32c", "ffi" },
   input = "measurement",
   output = "sealed",

   run = function(measurement, trip)
      local dkjson = require "dkjson"
      local mime = require "mime"
      local zlib = require "zlib"
      local openssl = require "openssl"
      local crc32c = require "luacrc32c"
      checkReferences(openssl, zlib, crc32c)

      local content = {}
      for key, value in pairs(measurement) do content[key] = value end
      content.raw = (mime.b64(measurement.raw))
      local json = dkjson.encode(content)
      local sha256 = openssl.digest.digest("sha256", json)
      compare.same("CRC-32 of lua-zlib and Windows",
                   math.tointeger(zlib.crc32()(json)), windowsCrc32(json))

      local compressed = zlib.deflate(zlib.BEST_COMPRESSION)(json, "finish")
      check(#compressed < #json, "lua-zlib: the data did not get smaller")
      compressed = trip:handover("compressed data", compressed)

      local key, iv = openssl.random(32), openssl.random(16)
      local data = check(
         openssl.cipher.encrypt("aes-256-cbc", compressed, key, iv))
      data = trip:handover("encrypted data", data)

      -- open the seal once, the station "unpack" repeats it after the trip
      local opened = check(
         openssl.cipher.decrypt("aes-256-cbc", data, key, iv))
      opened = zlib.inflate()(opened)
      compare.same("SHA-256 of the opened packet",
                   openssl.digest.digest("sha256", opened), sha256)
      return {
         data = data, key = key, iv = iv, sha256 = sha256,
         crc32c = math.tointeger(crc32c.value(data)),
      }
   end,
}
