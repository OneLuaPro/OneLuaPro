-- Decrypts, decompresses and reads the sealed packet. The same is done with
-- a packet that was sealed by other programs, so that an error that packing
-- and unpacking have in common is noticed.

local compare = require "roundtrip.compare"
local check = compare.check

local function open(sealed, trip, name)
   local openssl = require "openssl"
   local zlib = require "zlib"
   local cjson = require "cjson"

   local data = trip:handover(name .. ", encrypted", sealed.data)
   local compressed, err = openssl.cipher.decrypt("aes-256-cbc", data,
                                                  sealed.key, sealed.iv)
   check(compressed, name .. ": " .. tostring(err))
   compressed = trip:handover(name .. ", compressed", compressed)
   local json = zlib.inflate()(compressed)
   json = trip:handover(name .. ", JSON", json)
   compare.same(name .. ", SHA-256", openssl.digest.digest("sha256", json),
                sealed.sha256)

   local measurement = cjson.decode(json)
   measurement.raw = openssl.base64(measurement.raw, false)
   compare.same(name, measurement, trip.known.measurement)
   return measurement
end

return {
   modules = { "openssl", "zlib", "cjson" },
   input = "sealed",
   output = "measurement",

   run = function(sealed, trip)
      open(trip.known.sealed, trip, "reference packet")
      return open(sealed, trip, "own packet")
   end,
}
