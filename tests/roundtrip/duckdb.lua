-- duckdb.lua
--
-- Short functions for the stations that use DuckDB.

local compare = require "roundtrip.compare"
local check = compare.check

local duckdb = {}

-- A text as a literal in SQL, for names of files.
function duckdb.quote(text)
   return "'" .. text:gsub("'", "''") .. "'"
end

-- Opens an empty database in memory. It is closed at the end of the block
-- if it is stored in a variable with <close>.
function duckdb.open()
   local driver = require "luasql.duckdb"
   local environment = check(driver.duckdb())
   local connection = check(environment:connect(":memory:"))
   local database = {}

   -- Runs a statement with "?" for the parameters. A query returns its rows,
   -- each one a table with the names of the columns as keys.
   function database:run(sql, ...)
      local cursor, err = connection:execute(sql, ...)
      check(cursor, "DuckDB: " .. tostring(err))
      local rows = {}
      if type(cursor) ~= "userdata" then return rows end
      local row = cursor:fetch({}, "a")
      while row do
         rows[#rows + 1] = row
         row = cursor:fetch({}, "a")
      end
      cursor:close()
      return rows
   end

   return setmetatable(database, { __close = function()
      connection:close()
      environment:close()
   end })
end

return duckdb
