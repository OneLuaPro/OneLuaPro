-- The measurement in Oracle, written and read with luasql.oci8.

local compare = require "roundtrip.compare"
local server = require "roundtrip.server"

local DIALECT = {
   types = { text = "VARCHAR2(200 CHAR)", integer = "NUMBER(19)",
             float = "BINARY_DOUBLE", binary = "RAW(256)" },
   -- Oracle keeps only 15 digits of a float in a placeholder, so floats
   -- travel as text.
   placeholder = function(position, kind)
      local text = ":" .. position
      return kind == "float" and "TO_BINARY_DOUBLE(" .. text .. ")" or text
   end,
   float = function(value) return ("%.17g"):format(value) end,
   sha256 = "RAWTOHEX(STANDARD_HASH(content, 'SHA256'))",
   length = "LENGTH(note)",
}

return {
   modules = { "luasql.oci8", "openssl" },
   input = "measurement",
   output = "measurement",

   run = function(measurement, trip)
      local login = server.variables(trip, "ORACLE_TEST",
         { "HOST", "NAME", "USER", "PASSWORD" })
      local port = os.getenv("ORACLE_TEST_PORT") or "1521"
      local database <close> = server.connect("oci8",
         ("%s:%s/%s"):format(login.host, port, login.name),
         login.user, login.password)
      compare.check(database.connection:setoption("numbers", "exact"))
      -- the text of a float has a point, also on a German Windows
      database:run "ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,'"
      -- the encryption of Oracle Net itself cannot be proven with SQL
      local protocol = database:first
         "SELECT SYS_CONTEXT('USERENV', 'NETWORK_PROTOCOL') FROM dual"
      trip:note(protocol == "tcps" and "encrypted with TLS"
                or "encryption unknown, protocol " .. protocol)

      local result = server.visit(trip, measurement, database, DIALECT)
      -- Oracle stores an empty text as NULL
      result.comment = result.comment or ""
      return result
   end,
}
