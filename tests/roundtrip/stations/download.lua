-- Loads the same file over HTTPS with three modules: Lua-cURL, LuaSec and
-- DuckDB. The first two also have to refuse the connection if they only trust
-- a certificate that has nothing to do with the server. DuckDB always trusts
-- the certificates of Windows, too.

local compare = require "roundtrip.compare"
local duckdb = require "roundtrip.duckdb"
local check = compare.check

local HOST = "raw.githubusercontent.com"
-- the file belongs to a tag and never changes
local URL = "https://" .. HOST .. "/OneLuaPro/OneLuaPro/v5.5.1.0/LICENSE.txt"
local SHA256 = "1570ca85f8f6a354667c3d6807b0c0f9"
   .. "7eb8f2e967a5bae340ac3988ff4a27cc"
local TIMEOUT = 30              -- s

local LOADERS = {}

-- Without a file of certificates cURL uses those of Windows.
LOADERS["Lua-cURL"] = function(certificates)
   local curl = require "cURL"
   local parts = {}
   local request = curl.easy {
      url = URL,
      timeout = TIMEOUT,
      writefunction = function(part)
         parts[#parts + 1] = part
         return #part
      end,
   }
   if certificates then
      request:setopt_cainfo(certificates)
   else
      request:setopt_ssl_options(curl.SSLOPT_NATIVE_CA)
   end
   local ok, err = pcall(request.perform, request)
   local status = ok and request:getinfo_response_code()
   request:close()
   if not ok then return nil, tostring(err) end
   if status ~= 200 then return nil, "HTTP status " .. status end
   return table.concat(parts)
end

LOADERS["LuaSec"] = function(certificates, bundle)
   local https = require "ssl.https"
   local ltn12 = require "ltn12"
   https.TIMEOUT = TIMEOUT
   local parts = {}
   local ok, status = https.request {
      url = URL,
      sink = ltn12.sink.table(parts),
      protocol = "any",
      verify = { "peer", "fail_if_no_peer_cert" },
      cafile = certificates or bundle,
   }
   if not ok then return nil, tostring(status) end
   if status ~= 200 then return nil, "HTTP status " .. status end
   return table.concat(parts)
end

LOADERS["DuckDB"] = function()
   local database <close> = duckdb.open()
   database:run("SET http_timeout = " .. TIMEOUT)
   local ok, rows = pcall(database.run, database,
      "SELECT content FROM read_blob(" .. duckdb.quote(URL) .. ")")
   if not ok then return nil, rows end
   return rows[1].content
end

-- Writes a certificate that signs itself, made by lua-openssl.
local function writeForeignCertificate(path)
   local openssl = require "openssl"
   local key = openssl.pkey.new("rsa", 2048)
   local name = openssl.x509.name.new { { CN = "OneLuaPro round trip" } }
   local request = openssl.x509.req.new(name, key)
   local certificate = openssl.x509.new(1, request)
   local now = os.time()
   certificate:validat(now - 86400, now + 86400)
   check(certificate:sign(key, certificate))
   local file = check(io.open(path, "wb"))
   file:write(certificate:export())
   file:close()
end

return {
   modules = { "cURL", "ssl.https", "luasql.duckdb", "socket", "openssl" },
   input = "measurement",
   output = "measurement",

   run = function(measurement, trip)
      local socket = require "socket"
      local openssl = require "openssl"

      local connection = check(socket.tcp())
      connection:settimeout(5)
      local reachable, err = connection:connect(HOST, 443)
      connection:close()
      if not reachable then
         trip:skip("no connection to " .. HOST .. ": " .. tostring(err))
      end

      local bundle = trip.root .. "etc/ssl/cert.pem"
      local foreign = trip:file "foreign.pem"
      writeForeignCertificate(foreign)
      for name, load in pairs(LOADERS) do
         local content, problem = load(nil, bundle)
         check(content, name .. ": " .. tostring(problem))
         content = trip:handover("download of " .. name, content)
         compare.same("SHA-256 of the download with " .. name,
                      openssl.digest.digest("sha256", content), SHA256)
         check(name == "DuckDB" or not load(foreign),
               name .. " accepts a server with a wrong certificate")
      end
      return measurement
   end,
}
