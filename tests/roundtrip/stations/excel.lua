-- Excel opens a workbook that DuckDB has written, evaluates it with its own
-- functions and saves it under another name. DuckDB reads the result. So two
-- independent programs have to agree on the file format in both directions.

local compare = require "roundtrip.compare"
local duckdb = require "roundtrip.duckdb"
local office = require "roundtrip.office"
local check, quote = compare.check, duckdb.quote

local XL_OPEN_XML_WORKBOOK = 51

-- the values in the cells F1 to F3
local RESULTS = { "amplitude", "offset", "slope" }

-- Writes the two series with DuckDB, one row for each sample.
local function writeWorkbook(database, path, measurement)
   database:run [[CREATE TABLE sample (position INTEGER, ramp DOUBLE,
                                       tone DOUBLE)]]
   for position, ramp in ipairs(measurement.ramp) do
      database:run("INSERT INTO sample VALUES (?, ?, ?)", position, ramp,
                   measurement.tone[position])
   end
   database:run("COPY (FROM sample ORDER BY position) TO " .. quote(path)
      .. " (FORMAT xlsx, HEADER true)")
end

-- The same results as in the station "evaluate", calculated in another way.
-- The formula is written in English. LuaCOM passes it on so that Excel accepts
-- the name of the function, the comma and the point with every language of
-- Windows. The other functions are called through WorksheetFunction.
local function evaluate(excel, sheet)
   local functions = excel.WorksheetFunction
   local tone = sheet:Range("C2", "C201")
   for row, name in ipairs(RESULTS) do
      sheet:Range("E" .. row).Value2 = name
   end
   sheet:Range("G1").Value2 = functions:VarP(tone)
   sheet:Range("F1").Formula = "=POWER(2*G1,0.5)"
   sheet:Range("F2").Value2 = functions:Average(tone)
   sheet:Range("F3").Value2 = functions:Slope(sheet:Range("B96", "B106"),
                                              sheet:Range("A96", "A106"))
   excel:Calculate()
end

-- Excel: reads the series, adds the results and the texts and saves.
local function edit(excel, from, to, measurement, trip)
   local book = excel.Workbooks:Open(office.path(from))
   check(book, "Excel: the workbook of DuckDB was not opened")
   local guard <close> = setmetatable({}, { __close = function()
      book:Close(false)
   end })
   local sheet = book.Worksheets:Item(1)

   local cells = sheet:Range("A2", "C201").Value2
   cells = trip:handover("cells read by Excel", cells)
   for position, row in ipairs(cells) do
      compare.same("row " .. position .. " in Excel", row,
         { position + 0.0, measurement.ramp[position],
           measurement.tone[position] })
   end
   compare.same("rows in Excel", #cells, #measurement.ramp)

   evaluate(excel, sheet)
   -- Excel keeps 15 digits, so the serial number travels as a text
   sheet:Range("E4", "F6").NumberFormat = "@"
   sheet:Range("E4", "F6").Value2 = {
      { "device", measurement.device },
      { "serial", tostring(measurement.serial) },
      { "note", measurement.note },
   }
   book:SaveAs(office.path(to), XL_OPEN_XML_WORKBOOK)
end

local function readWorkbook(database, path, measurement)
   local result = {}
   for name, value in pairs(measurement) do result[name] = value end
   result.evaluation = {}
   for name, value in pairs(measurement.evaluation) do
      result.evaluation[name] = value
   end

   local rows = database:run("SELECT * FROM read_xlsx(" .. quote(path)
      .. ", header = true, range = 'A1:C201') ORDER BY position")
   result.ramp, result.tone = {}, {}
   for i, row in ipairs(rows) do
      result.ramp[i], result.tone[i] = row.ramp, row.tone
   end
   rows = database:run("SELECT * FROM read_xlsx(" .. quote(path)
      .. ", header = false, range = 'E1:F6', all_varchar = true)"
      .. " AS cells (name, value)")
   for i, name in ipairs(RESULTS) do
      compare.same("name in row " .. i, rows[i].name, name)
      local digits = name == "slope" and "%.4f" or "%.5f"
      result.evaluation[name] =
         tonumber(digits:format(tonumber(rows[i].value)))
   end
   result.device = rows[4].value
   result.serial = math.tointeger(tonumber(rows[5].value))
   result.note = rows[6].value
   return result
end

return {
   modules = { "luacom", "luasql.duckdb" },
   input = "measurement",
   output = "measurement",

   run = function(measurement, trip)
      local excel = office.start(trip, "Excel")
      excel.DisplayAlerts = false
      local database <close> = duckdb.open()

      local original = trip:file "duckdb.xlsx"
      writeWorkbook(database, original, measurement)
      -- Only values are damaged and no file, because Excel may answer to a
      -- broken file with a window that waits for the user.
      local edited = trip:file "excel.xlsx"
      edit(excel, original, edited, measurement, trip)
      local result = readWorkbook(database, edited, measurement)
      return trip:handover("workbook of Excel", result)
   end,

   finish = function() office.quit "Excel" end,
}
