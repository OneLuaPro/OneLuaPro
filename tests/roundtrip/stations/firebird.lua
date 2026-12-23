-- The measurement in Firebird, written and read with luasql.firebird.

local server = require "roundtrip.server"

local DIALECT = {
   types = { text = "VARCHAR(200) CHARACTER SET UTF8", integer = "BIGINT",
             float = "DOUBLE PRECISION", binary = "BLOB" },
   sha256 = "HEX_ENCODE(CRYPT_HASH(content USING SHA256))",
   length = "CHAR_LENGTH(note)",
}

return {
   modules = { "luasql.firebird", "openssl" },
   input = "measurement",
   output = "measurement",

   run = function(measurement, trip)
      local login = server.variables(trip, "FIREBIRD_TEST",
                                     { "SOURCE", "USER", "PASSWORD" })
      local database <close> = server.connect("firebird", login.source,
         login.user, login.password)
      local cipher = database:first [[
         SELECT RDB$GET_CONTEXT('SYSTEM', 'WIRE_CRYPT_PLUGIN')
         FROM RDB$DATABASE]]
      trip:note(cipher and "encrypted with " .. cipher or "not encrypted")
      return server.visit(trip, measurement, database, DIALECT)
   end,
}
