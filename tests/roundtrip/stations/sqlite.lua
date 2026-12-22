-- Stores the measurement in a SQLite file with LuaSQL. lsqlite3 reads it,
-- calls a Lua function from SQL and makes a copy, which LuaSQL reads again.
-- Each of the two modules contains a SQLite of its own.

local compare = require "roundtrip.compare"
local check = compare.check

-- everything except the two series and the lists
local FIELDS = { "device", "serial", "comment", "note", "raw" }

local function connect(path)
   local driver = require "luasql.sqlite3"
   local environment = check(driver.sqlite3())
   local connection = check(environment:connect(path))
   return connection, setmetatable({}, { __close = function()
      connection:close()
      environment:close()
   end }), driver.type
end

local function write(path, measurement)
   local connection, guard <close>, types = connect(path)
   local function run(sql, ...)
      check(connection:execute(sql, ...))
   end
   -- columns without a type keep the type of each value
   run "CREATE TABLE field (name TEXT PRIMARY KEY, value)"
   run "CREATE TABLE evaluation (name TEXT PRIMARY KEY, value)"
   run "CREATE TABLE number (position INTEGER PRIMARY KEY, value)"
   run [[CREATE TABLE sample (position INTEGER PRIMARY KEY,
                              ramp REAL, tone REAL)]]
   for _, name in ipairs(FIELDS) do
      local value = measurement[name]
      if name == "raw" then value = { value, types.binary } end
      run("INSERT INTO field VALUES (?, ?)", name, value)
   end
   for name, value in pairs(measurement.evaluation) do
      run("INSERT INTO evaluation VALUES (?, ?)", name, value)
   end
   for position, value in ipairs(measurement.numbers) do
      run("INSERT INTO number VALUES (?, ?)", position, value)
   end
   connection:setautocommit(false)
   local insert = check(
      connection:prepare "INSERT INTO sample VALUES (?, ?, ?)")
   for position, ramp in ipairs(measurement.ramp) do
      check(insert:execute(position, ramp, measurement.tone[position]))
   end
   insert:close()
   check(connection:commit())
end

-- Copies the database. The copy gets the tone with the opposite sign,
-- calculated by a Lua function that SQLite calls for every row.
local function copy(from, to, measurement)
   local lsqlite3 = require "lsqlite3"
   local openssl = require "openssl"
   local source, _, err = lsqlite3.open(from)
   check(source, "lsqlite3: " .. tostring(err))
   local target = check(lsqlite3.open(to))
   local guard <close> = setmetatable({}, { __close = function()
      source:close()
      target:close()
   end })

   -- the functions of sqlean are built in
   for sum in source:urows [[SELECT hex(crypto_sha256(value)) FROM field
                             WHERE name = 'raw']] do
      compare.same("SHA-256 of sqlean", sum:lower(),
                   openssl.digest.digest("sha256", measurement.raw))
   end

   local backup = check(
      lsqlite3.backup_init(target, "main", source, "main"))
   compare.same("backup of lsqlite3", backup:step(-1), lsqlite3.DONE)
   backup:finish()

   local calls = 0
   target:create_function("negative", 1, function(context, value)
      calls = calls + 1
      context:result_number(-value)
   end)
   local status = target:exec "UPDATE sample SET tone = negative(tone)"
   compare.same("lsqlite3", status, lsqlite3.OK)
   compare.same("calls of the Lua function", calls, #measurement.tone)
end

local function read(path)
   local connection, guard <close> = connect(path)
   local function each(sql, action)
      local cursor = check(connection:execute(sql))
      local row = { cursor:fetch() }
      while row[1] do
         action(table.unpack(row))
         row = { cursor:fetch() }
      end
      cursor:close()
   end

   local result = { evaluation = {}, numbers = {}, ramp = {}, tone = {} }
   each("SELECT name, value FROM field", function(name, value)
      result[name] = value
   end)
   each("SELECT name, value FROM evaluation", function(name, value)
      result.evaluation[name] = value
   end)
   each("SELECT position, value FROM number", function(position, value)
      result.numbers[position] = value
   end)
   each("SELECT position, ramp, tone FROM sample",
        function(position, ramp, tone)
           result.ramp[position] = ramp
           result.tone[position] = 0.0 - tone
        end)
   return result
end

return {
   modules = { "luasql.sqlite3", "lsqlite3", "openssl" },
   input = "measurement",
   output = "measurement",

   run = function(measurement, trip)
      local first = trip:file "luasql.sqlite"
      write(first, measurement)
      trip:handoverFile("file of LuaSQL", first, "Zeile 1")

      local second = trip:file "lsqlite3.sqlite"
      copy(first, second, measurement)
      trip:handoverFile("file of lsqlite3", second, "Zeile 1")
      return read(second)
   end,
}
