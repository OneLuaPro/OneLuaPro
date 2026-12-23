-- The measurement in PostgreSQL: written with luasql.postgres, the samples
-- copied by DuckDB (postgres_scanner), everything read through ODBC.

local duckdb = require "roundtrip.duckdb"
local server = require "roundtrip.server"
local quote = duckdb.quote

local DIALECT = {
   types = { text = "VARCHAR(200)", integer = "BIGINT",
             float = "DOUBLE PRECISION", binary = "BYTEA" },
   placeholder = function(position) return "$" .. position end,
   sha256 = "encode(sha256(content), 'hex')",
   length = "char_length(note)",
}

return {
   modules = { "luasql.postgres", "luasql.duckdb", "luasql.odbc", "openssl" },
   input = "measurement",
   output = "measurement",

   run = function(measurement, trip)
      local login = server.variables(trip, "POSTGRES_TEST",
         { "HOST", "PORT", "NAME", "USER", "PASSWORD" })
      local database <close> = server.connect("postgres", login.name,
         login.user, login.password, login.host, login.port)
      local tls = database:first [[SELECT version FROM pg_stat_ssl
                                   WHERE pid = pg_backend_pid()]]
      trip:note(tls and "encrypted with " .. tls or "not encrypted")

      local reader <close> = server.connect("odbc", "luatest_pg", login.user,
                                            login.password)
      return server.visit(trip, measurement, database, DIALECT, {
         reader = reader,
         copy = function(from, to)
            local copier <close> = duckdb.open()
            copier:run(([[CREATE SECRET login (TYPE postgres, HOST %s,
                             PORT %s, DATABASE %s, USER %s, PASSWORD %s)]])
               :format(quote(login.host), quote(login.port),
                       quote(login.name), quote(login.user),
                       quote(login.password)))
            copier:run "ATTACH '' AS server (TYPE postgres, SECRET login)"
            copier:run(([[CREATE TABLE server.%s AS
                          SELECT item, ramp, -tone AS tone FROM server.%s]])
               :format(to, from))
         end,
      })
   end,
}
