-- server.lua
--
-- Common part of the stations that use a database server. The measurement is
-- written into three tables with one module and read again, if possible with
-- another one. The server has to understand what it stores: it calculates a
-- checksum and counts characters.

local compare = require "roundtrip.compare"
local check = compare.check

local server = {}

-- prefix of the tables, which are deleted at the end of a visit
local PREFIX = "olp_roundtrip_"

-- header    one row with the texts, the serial number and the binary data
-- number    the list "numbers" (label 1, 2, ...) and the evaluation
-- sample    the two series
-- copy      a copy of sample, made by another module, with the opposite sign
--           of the tone
local TABLES = { "header", "number", "sample", "copy" }

local COLUMNS = {
   header = { { "device", "text" }, { "serial", "integer" },
              { "remark", "text" }, { "note", "text" },
              { "content", "binary" } },
   number = { { "label", "text" }, { "whole", "integer" },
              { "fraction", "float" } },
   sample = { { "item", "integer" }, { "ramp", "float" },
              { "tone", "float" } },
}

-- the damaged sample of the trial run
local PROBE = 100

-- Reads the environment variables <prefix>_<name>. Skips the station if one
-- of them is not set. The user and the password never appear in a message.
function server.variables(trip, prefix, names)
   if not trip.servers then trip:skip("no --servers") end
   local values = {}
   for _, name in ipairs(names) do
      local value = os.getenv(prefix .. "_" .. name)
      if not value then trip:skip(prefix .. "_" .. name .. " is not set") end
      values[name:lower()] = value
   end
   trip:secret(values.user)
   trip:secret(values.password)
   return values
end

-- Opens a connection with a driver of LuaSQL. It is closed at the end of the
-- block if it is stored in a variable with <close>.
function server.connect(name, ...)
   local driver = require("luasql." .. name)
   local environment = check(driver[name]())
   local connection, err = environment:connect(...)
   if not connection then
      environment:close()
      error("luasql." .. name .. ": " .. tostring(err), 0)
   end
   local database = { connection = connection, types = driver.type }

   -- Runs a statement.
   function database:run(sql, ...)
      check(connection:execute(sql, ...))
   end

   -- Runs a query and calls action with the values of each row. The first
   -- one must not be NULL.
   function database:each(sql, action)
      local cursor = check(connection:execute(sql))
      local row = { cursor:fetch() }
      while row[1] ~= nil do
         action(table.unpack(row, 1, 10))
         row = { cursor:fetch() }
      end
      check(row[2] == nil, row[2])
      cursor:close()
   end

   -- Returns the values of the first row.
   function database:first(sql)
      local cursor = check(connection:execute(sql))
      local row = table.pack(cursor:fetch())
      check(row[1] ~= nil or row[2] == nil, row[2])
      cursor:close()
      return table.unpack(row, 1, row.n)
   end

   return setmetatable(database, { __close = function()
      connection:close()
      environment:close()
   end })
end

function server.table(name) return PREFIX .. name end

-- The dialect describes the SQL of a server:
--   types         names of the types text, integer, float and binary
--   placeholder   function(position, kind), "?" if missing
--   float         function(value), converts a float for its placeholder
--   sha256        checksum of the column content in hexadecimal digits
--   length        number of characters of the column note
--   options       end of CREATE TABLE
local function placeholder(dialect, position, kind)
   return dialect.placeholder and dialect.placeholder(position, kind) or "?"
end

local function convert(dialect, types, kind, value)
   if value == nil then return types.null end
   if kind == "binary" then return { value, types.binary } end
   if kind == "float" and dialect.float then return dialect.float(value) end
   return value
end

local function drop(database)
   -- fails if the table does not exist
   for _, name in ipairs(TABLES) do
      database.connection:execute("DROP TABLE " .. server.table(name))
   end
end

local function create(database, dialect)
   for name, columns in pairs(COLUMNS) do
      local parts = {}
      for i, column in ipairs(columns) do
         parts[i] = column[1] .. " " .. dialect.types[column[2]]
      end
      database:run(("CREATE TABLE %s (%s)%s"):format(server.table(name),
         table.concat(parts, ", "), dialect.options or ""))
   end
end

local function insert(database, dialect, name, rows)
   local columns = COLUMNS[name]
   local places = {}
   for i, column in ipairs(columns) do
      places[i] = placeholder(dialect, i, column[2])
   end
   local statement = check(database.connection:prepare(
      ("INSERT INTO %s VALUES (%s)"):format(server.table(name),
                                          table.concat(places, ", "))))
   for _, row in ipairs(rows) do
      local values = {}
      for i, column in ipairs(columns) do
         values[i] = convert(dialect, database.types, column[2], row[i])
      end
      check(statement:execute(values))
   end
   check(statement:close())
end

-- Writes the measurement into new tables, in one transaction.
local function write(database, dialect, measurement)
   drop(database)
   create(database, dialect)

   local numbers = {}
   local function add(label, value)
      local whole = math.type(value) == "integer"
      numbers[#numbers + 1] = { tostring(label), whole and value or nil,
                                not whole and value or nil }
   end
   for i, value in ipairs(measurement.numbers) do add(i, value) end
   for name, value in pairs(measurement.evaluation) do add(name, value) end
   local samples = {}
   for i, ramp in ipairs(measurement.ramp) do
      samples[i] = { i, ramp, measurement.tone[i] }
   end

   local connection = database.connection
   check(connection:setautocommit(false))
   insert(database, dialect, "header", {
      { measurement.device, measurement.serial, measurement.comment,
        measurement.note, measurement.raw },
   })
   insert(database, dialect, "number", numbers)
   insert(database, dialect, "sample", samples)
   check(connection:commit())
   check(connection:setautocommit(true))
end

-- Does the server see the same content?
local function checkContent(database, dialect, measurement)
   local openssl = require "openssl"
   local sum, length = database:first(("SELECT %s, %s FROM %s"):format(
      dialect.sha256, dialect.length, server.table "header"))
   compare.same("SHA-256 of the server", sum:lower(),
                openssl.digest.digest("sha256", measurement.raw))
   compare.same("characters counted by the server", math.tointeger(length),
                utf8.len(measurement.note))
end

-- Like trip:handoverFile, for one value in a table.
local function handover(trip, step, database, dialect, name, column, key,
                        value, target)
   local result = trip:handover(step, value, target)
   if result == value then return end
   local kind = math.type(value) == "float" and "float" or "text"
   database:run(("UPDATE %s SET %s = %s WHERE %s"):format(
      server.table(name), column, placeholder(dialect, 1, kind), key),
      convert(dialect, database.types, kind, result))
end

local function read(database, samples, sign)
   local result = { evaluation = {}, numbers = {}, ramp = {}, tone = {} }
   database:each("SELECT device, serial, remark, note, content FROM "
      .. server.table "header", function(device, serial, remark, note, raw)
      result.device, result.serial, result.note = device, serial, note
      result.comment, result.raw = remark, raw
   end)
   database:each("SELECT label, whole, fraction FROM "
      .. server.table "number", function(label, whole, fraction)
      local value = whole
      if value == nil then value = fraction end
      local position = math.tointeger(tonumber(label))
      if position then
         result.numbers[position] = value
      else
         result.evaluation[label] = value
      end
   end)
   database:each("SELECT item, ramp, tone FROM " .. server.table(samples)
      .. " ORDER BY item", function(item, ramp, tone)
      result.ramp[item] = ramp
      result.tone[item] = sign * tone
   end)
   return result
end

-- The visit of a server. With options.copy, another module makes a copy of
-- the samples in the function copy(from, to), and options.reader is the
-- connection of a third module that reads everything.
function server.visit(trip, measurement, database, dialect, options)
   options = options or {}
   local guard <close> = setmetatable({}, { __close = function()
      drop(database)
   end })
   write(database, dialect, measurement)
   checkContent(database, dialect, measurement)
   handover(trip, "table header", database, dialect, "header", "note",
            "serial = " .. measurement.serial, measurement.note, "Zeile 1")

   local samples, sign = "sample", 1.0
   if options.copy then
      samples, sign = "copy", -1.0
      options.copy(server.table "sample", server.table "copy")
   end
   handover(trip, "table " .. samples, database, dialect, samples, "tone",
            "item = " .. PROBE, sign * measurement.tone[PROBE])
   return read(options.reader or database, samples, sign)
end

return server
