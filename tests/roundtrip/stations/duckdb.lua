-- The measurement travels through the file formats of DuckDB: JSON, Parquet,
-- Excel, GeoPackage and SQLite. Each step uses another extension. lsqlite3
-- reads the last file.

local compare = require "roundtrip.compare"
local duckdb = require "roundtrip.duckdb"
local check, quote = compare.check, duckdb.quote

local EXTENSIONS = {
   "aws", "azure", "core_functions", "excel", "fts", "httpfs", "json",
   "mysql_scanner", "odbc_scanner", "parquet", "postgres_scanner", "spatial",
   "sqlite_scanner", "vss",
}

-- Extensions that need a server are only checked for being loaded.
local function checkExtensions(database)
   local loaded = {}
   for _, row in ipairs(database:run [[SELECT extension_name AS name
                                       FROM duckdb_extensions()
                                       WHERE loaded]]) do
      loaded[row.name] = true
   end
   for _, name in ipairs(EXTENSIONS) do
      check(loaded[name], "DuckDB: extension " .. name .. " is not loaded")
   end
end

-- fts: the search for "quote" has to find the note, which contains "quoted".
local function checkSearch(database)
   database:run [[CREATE TABLE field AS
                  SELECT key AS name, value ->> '$' AS content
                  FROM packet, json_each(packet.header)]]
   database:run "PRAGMA create_fts_index('field', 'name', 'content')"
   local rows = database:run [[
      SELECT name FROM (SELECT name, fts_main_field.match_bm25(name, 'quote')
                               AS score FROM field)
      WHERE score IS NOT NULL]]
   compare.same("full text search", rows, { { name = "note" } })
end

-- vss: which three neighbouring values of the ramp are the most similar to
-- those at sample 100, shifted a little?
local function checkSimilarity(database, ramp)
   database:run [[CREATE TABLE piece AS
                  SELECT a.position,
                         [a.ramp, b.ramp, c.ramp]::FLOAT[3] AS vector
                  FROM sample a JOIN sample b ON b.position = a.position + 1
                                JOIN sample c ON c.position = a.position + 2]]
   database:run "CREATE INDEX piece_index ON piece USING HNSW (vector)"
   local wanted = ("[%.6f, %.6f, %.6f]::FLOAT[3]"):format(
      ramp[100] + 0.01, ramp[101] - 0.01, ramp[102] + 0.01)
   local rows = database:run(([[SELECT position FROM piece
      ORDER BY array_distance(vector, %s) LIMIT 1]]):format(wanted))
   compare.same("most similar piece", rows, { { position = 100 } })
end

-- spatial: transformation of a coordinate with PROJ, area with GEOS. The
-- central meridian of UTM zone 32 has the easting 500000 by definition.
local function checkGeometry(database)
   local row = database:run [[
      SELECT ST_X(ST_Transform(ST_Point(9, 48), 'EPSG:4326', 'EPSG:25832',
                               always_xy := true)) AS easting,
             ST_Area(ST_ConvexHull(ST_GeomFromText(
                'MULTIPOINT (0 0, 4 0, 4 3, 0 3, 2 1)'))) AS area]][1]
   compare.same("geometry", row, { easting = 500000.0, area = 12.0 },
                { tolerance = 1e-3 })
end

local function readSqlite(path)
   local lsqlite3 = require "lsqlite3"
   local cjson = require "cjson"
   local file, _, err = lsqlite3.open(path)
   check(file, "lsqlite3: " .. tostring(err))
   local guard <close> = setmetatable({}, { __close = function()
      file:close()
   end })
   local result
   for header in file:urows "SELECT header FROM packet" do
      result = cjson.decode(header)
   end
   check(result, "lsqlite3: the table packet is empty")
   result.ramp, result.tone = {}, {}
   for row in file:nrows "SELECT * FROM sample ORDER BY position" do
      result.ramp[row.position] = row.ramp
      result.tone[row.position] = row.tone
   end
   return result
end

return {
   modules = { "luasql.duckdb", "lsqlite3", "dkjson", "cjson", "openssl" },
   input = "measurement",
   output = "measurement",

   run = function(measurement, trip)
      local dkjson = require "dkjson"
      local openssl = require "openssl"
      local database <close> = duckdb.open()
      checkExtensions(database)

      -- json
      local header = {}
      for name, value in pairs(measurement) do header[name] = value end
      header.raw = openssl.base64(measurement.raw, true)
      header.ramp, header.tone = nil, nil
      local path = trip:file "packet.json"
      local file = check(io.open(path, "wb"))
      file:write(dkjson.encode { header = header, ramp = measurement.ramp,
                                 tone = measurement.tone })
      file:close()
      trip:handoverFile("JSON file", path, "Zeile 1")
      database:run("CREATE TABLE packet AS SELECT * FROM read_json("
         .. quote(path) .. [[, columns = { header: 'JSON',
                               ramp: 'DOUBLE[]', tone: 'DOUBLE[]' })]])
      database:run [[CREATE TABLE sample AS
         SELECT unnest(range(1, len(ramp) + 1)) AS position,
                unnest(ramp) AS ramp, unnest(tone) AS tone FROM packet]]

      -- parquet
      path = trip:file "samples.parquet"
      database:run("COPY sample TO " .. quote(path) .. " (FORMAT parquet)")
      trip:handoverFile("Parquet file", path)

      -- excel
      local workbook = trip:file "samples.xlsx"
      database:run("COPY (FROM read_parquet(" .. quote(path) .. ")) TO "
         .. quote(workbook) .. " (FORMAT xlsx, HEADER true)")
      trip:handoverFile("Excel file", workbook)

      -- spatial: each pair of values is a point on a map
      local map = trip:file "samples.gpkg"
      database:run("COPY (SELECT position::INTEGER AS position, "
         .. "ST_Point(ramp, tone) AS point FROM read_xlsx(" .. quote(workbook)
         .. ", header = true)) TO " .. quote(map)
         .. " (FORMAT gdal, DRIVER 'GPKG')")
      -- damage the coordinates of one point, as the file contains them
      trip:handoverFile("GeoPackage", map,
         ("<dd"):pack(measurement.ramp[100], measurement.tone[100]))

      -- sqlite_scanner
      path = trip:file "samples.sqlite"
      database:run("ATTACH " .. quote(path) .. " AS lite (TYPE sqlite)")
      database:run [[CREATE TABLE lite.packet AS
                     SELECT header::VARCHAR AS header FROM packet]]
      database:run("CREATE TABLE lite.sample AS SELECT position, "
         .. "ST_X(geom) AS ramp, ST_Y(geom) AS tone FROM ST_Read("
         .. quote(map) .. ")")
      database:run "DETACH lite"
      trip:handoverFile("SQLite file", path,
         (">d"):pack(measurement.tone[100]))

      checkSearch(database)
      checkSimilarity(database, measurement.ramp)
      checkGeometry(database)

      local result = readSqlite(path)
      result.raw = openssl.base64(result.raw, false)
      return result
   end,
}
