-- The measurement in MariaDB: written with luasql.mysql, the samples copied
-- by DuckDB (mysql_scanner), everything read through ADO.

local duckdb = require "roundtrip.duckdb"
local server = require "roundtrip.server"
local quote = duckdb.quote

local DIALECT = {
   types = { text = "VARCHAR(200)", integer = "BIGINT", float = "DOUBLE",
             binary = "VARBINARY(256)" },
   sha256 = "SHA2(content, 256)",
   length = "CHAR_LENGTH(note)",
   options = " CHARACTER SET utf8mb4",
}

return {
   modules = { "luasql.mysql", "luasql.duckdb", "luasql.ado", "luacom",
               "openssl" },
   input = "measurement",
   output = "measurement",

   run = function(measurement, trip)
      local login = server.variables(trip, "MYSQL_TEST",
         { "HOST", "PORT", "NAME", "USER", "PASSWORD" })
      local database <close> = server.connect("mysql", login.name,
         login.user, login.password, login.host, tonumber(login.port))
      local _, tls = database:first "SHOW SESSION STATUS LIKE 'Ssl_version'"
      trip:note(tls ~= "" and "encrypted with " .. tls or "not encrypted")

      local reader <close> = server.connect("ado",
         "Provider=MSDASQL;DSN=luatest_mariadb", login.user, login.password)
      return server.visit(trip, measurement, database, DIALECT, {
         reader = reader,
         copy = function(from, to)
            local copier <close> = duckdb.open()
            copier:run(([[CREATE SECRET login (TYPE mysql, HOST %s,
                             PORT %s, DATABASE %s, USER %s, PASSWORD %s)]])
               :format(quote(login.host), quote(login.port),
                       quote(login.name), quote(login.user),
                       quote(login.password)))
            copier:run "ATTACH '' AS server (TYPE mysql, SECRET login)"
            copier:run(([[CREATE TABLE server.%s AS
                          SELECT item, ramp, -tone AS tone FROM server.%s]])
               :format(to, from))
         end,
      })
   end,
}
