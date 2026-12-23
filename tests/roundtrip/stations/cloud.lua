-- The sealed packet travels through the cloud: AWS S3, Azure Blob Storage and
-- Google Cloud Storage. lcloud uploads it, copies it from one service to the
-- next and downloads it again. DuckDB reads every copy with its own network
-- code (httpfs, aws, azure). A service without its variables is left out.

local compare = require "roundtrip.compare"
local duckdb = require "roundtrip.duckdb"
local check = compare.check
local quote = duckdb.quote

local NAME = "Meßreihe Ω 😀.bin"
local TYPE = "application/x-olp-roundtrip"
local TIMEOUT = 30              -- s without progress

-- Returns the value of an environment variable, nil if it is empty.
local function var(name)
   local value = os.getenv(name)
   return value ~= "" and value or nil
end

-- Returns the first name whose variable is not set.
local function firstMissing(...)
   for _, name in ipairs { ... } do
      if not var(name) then return name end
   end
end

-- Returns the bucket in a variable of the form <scheme>://<bucket>/<object>.
local function bucketOf(variable, scheme)
   return check(var(variable):match("^" .. scheme .. "://([^/]+)"),
                variable .. " does not begin with " .. scheme .. "://<bucket>")
end

-- The variables are those of the live tests of lcloud.
--   missing   returns the name of a variable that is necessary and not set
--   root      returns the address of the bucket or container
--   reader    returns the same address for DuckDB, if it is different
--   login     returns the options of CREATE SECRET for DuckDB
local S3 = { name = "S3", provider = "s3" }

function S3.missing()
   return firstMissing("AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY")
      or not var "AWS_TEST_S3_BUCKET" and firstMissing "AWS_TEST_S3_URL"
end

function S3.root()
   return "s3://" .. (var "AWS_TEST_S3_BUCKET"
                      or bucketOf("AWS_TEST_S3_URL", "s3"))
end

function S3.login()
   -- the extension aws reads the variables itself
   local options = "TYPE s3, PROVIDER credential_chain, CHAIN 'env'"
   local endpoint = var "AWS_ENDPOINT_URL_S3" or var "AWS_ENDPOINT_URL"
   if not endpoint then return options end
   -- a service that is compatible with S3
   local scheme, host = endpoint:match("^(https?)://(.-)/*$")
   check(host, "the endpoint for S3 is not a URL")
   return ("%s, ENDPOINT %s, URL_STYLE 'path', USE_SSL %s"):format(
      options, quote(host), scheme == "https")
end

local AZURE = { name = "Azure", provider = "azure" }

function AZURE.missing()
   -- either a connection string or a service principal
   if not var "AZURE_TENANT_ID" then
      return firstMissing("AZURE_STORAGE_CONNECTION_STRING",
                          "AZURE_TEST_CONTAINER")
   end
   return not var "AZURE_STORAGE_CONNECTION_STRING"
      and firstMissing("AZURE_CLIENT_ID", "AZURE_CLIENT_SECRET",
                       "AZURE_STORAGE_ACCOUNT")
      or firstMissing "AZURE_TEST_CONTAINER"
end

function AZURE.root() return "az://" .. var "AZURE_TEST_CONTAINER" end

function AZURE.reader()
   if var "AZURE_STORAGE_CONNECTION_STRING" then return AZURE.root() end
   return ("az://%s.blob.core.windows.net/%s"):format(
      var "AZURE_STORAGE_ACCOUNT", var "AZURE_TEST_CONTAINER")
end

function AZURE.login()
   local connection = var "AZURE_STORAGE_CONNECTION_STRING"
   if connection then
      return "TYPE azure, CONNECTION_STRING " .. quote(connection)
   end
   return ([[TYPE azure, PROVIDER service_principal, TENANT_ID %s,
             CLIENT_ID %s, CLIENT_SECRET %s, ACCOUNT_NAME %s]]):format(
      quote(var "AZURE_TENANT_ID"), quote(var "AZURE_CLIENT_ID"),
      quote(var "AZURE_CLIENT_SECRET"), quote(var "AZURE_STORAGE_ACCOUNT"))
end

local GCS = { name = "Google", provider = "gcs" }

function GCS.missing()
   return firstMissing("GCS_HMAC_ACCESS_ID", "GCS_HMAC_SECRET",
                       "GCS_TEST_URL")
end

function GCS.root() return "gs://" .. bucketOf("GCS_TEST_URL", "gs") end

function GCS.login()
   return ("TYPE gcs, KEY_ID %s, SECRET %s"):format(
      quote(var "GCS_HMAC_ACCESS_ID"), quote(var "GCS_HMAC_SECRET"))
end

-- the services in the order of the trip
local SERVICES = { S3, AZURE, GCS }

local SECRETS = {
   "AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY", "AWS_SESSION_TOKEN",
   "AZURE_STORAGE_CONNECTION_STRING", "AZURE_TENANT_ID", "AZURE_CLIENT_ID",
   "AZURE_CLIENT_SECRET", "GCS_HMAC_ACCESS_ID", "GCS_HMAC_SECRET",
}

-- Like check, for the results of lcloud. The message names the step.
local function done(step, ok, problem)
   return check(ok, step .. ": " .. tostring(problem))
end

local function hideSecrets(trip)
   for _, name in ipairs(SECRETS) do trip:secret(var(name) or "") end
   -- the parts of the connection string can appear alone
   local connection = var "AZURE_STORAGE_CONNECTION_STRING" or ""
   for _, part in ipairs { "AccountKey=([^;]+)",
                           "SharedAccessSignature=([^;]+)",
                           "[?&;=]sig=([^&;]+)" } do
      trip:secret(connection:match(part) or "")
   end
end

-- Returns the services with variables. The other ones become a remark in the
-- travel pass.
local function findServices(trip)
   if not trip.cloud then trip:skip("no --cloud") end
   local found, names, missing = {}, {}, {}
   for _, service in ipairs(SERVICES) do
      local variable = service.missing()
      if variable then
         missing[#missing + 1] = variable .. " is not set"
      else
         found[#found + 1] = service
         names[#names + 1] = service.name
      end
   end
   if #found == 0 then trip:skip(table.concat(missing, ", ")) end
   trip:note(table.concat(names, " - "))
   for _, text in ipairs(missing) do trip:note(text) end
   return found
end

return {
   modules = { "lcloud", "cURL", "luasql.duckdb", "openssl" },
   input = "sealed",
   output = "sealed",

   run = function(sealed, trip)
      local lcloud = require "lcloud"
      local openssl = require "openssl"
      hideSecrets(trip)
      local services = findServices(trip)
      local function sha256(data)
         return openssl.digest.digest("sha256", data)
      end
      local sum = sha256(sealed.data)

      local fs = lcloud.new { timeout = TIMEOUT }
      local database <close> = duckdb.open()
      for _, service in ipairs(services) do
         done("login to " .. service.name, fs:auth(service.provider))
         database:run(("CREATE SECRET %s (%s)"):format(service.provider,
                                                       service.login()))
      end

      -- a new folder for every visit, removed at the end
      local folder = "/olp-roundtrip-" .. openssl.hex(openssl.random(8)) .. "/"
      local visited = {}
      local cleanup <close> = setmetatable({}, { __close = function(_, err)
         local problems = {}
         for _, service in ipairs(visited) do
            local ok, problem = fs:rm(service.root() .. folder,
                                      { recursive = true })
            if not ok then
               problems[#problems + 1] = ("%s, %s not removed: %s"):format(
                  service.name, folder, tostring(problem))
            end
         end
         -- an earlier error is more important
         check(err or #problems == 0, table.concat(problems, "; "))
      end })

      local path = trip:file "cloud.bin"
      local file = check(io.open(path, "wb"))
      check(file:write(sealed.data))
      file:close()

      local options = { contentType = TYPE, metadata = { sha256 = sum } }
      local last
      for _, service in ipairs(services) do
         visited[#visited + 1] = service
         local target = service.root() .. folder .. NAME
         if last then
            done("copy to " .. service.name, fs:copy(last, target))
         else
            done("upload to " .. service.name,
                 fs:upload(path, target, options))
         end

         local where = "packet in " .. service.name
         local data = trip:handover(where, sealed.data)
         if data ~= sealed.data then
            done(where, fs:write(target, data, options))
         end

         local stat = done(where, fs:stat(target))
         compare.same(where .. ", properties", {
            size = stat.size, type = stat.contentType,
            sha256 = stat.metadata.sha256,
         }, { size = #sealed.data, type = TYPE, sha256 = sum })
         local rows = database:run(("SELECT content FROM read_blob(%s)")
            :format(quote((service.reader or service.root)()
                          .. folder .. NAME)))
         compare.same(where .. ", SHA-256 with DuckDB",
                      sha256(check(rows[1], where .. ": not found by DuckDB")
                             .content), sum)
         last = target
      end

      done("download", fs:download(last, path))
      trip:handoverFile("downloaded packet", path)
      file = check(io.open(path, "rb"))
      local result = {}
      for key, value in pairs(sealed) do result[key] = value end
      result.data = file:read("a")
      file:close()
      compare.same("downloaded packet, SHA-256", sha256(result.data), sum)
      return result
   end,
}
