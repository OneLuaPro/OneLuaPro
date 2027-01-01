# Round trip

`tests/roundtrip.lua` sends a known packet of data through many modules of the distribution and checks at every station whether the content is still right. It shows that the modules work together, all in one process. A deep test of a single module is the job of the repository of that module.

- [Running it](#running-it)
- [Stations](#stations)
- [Trial with a damaged packet](#trial-with-a-damaged-packet)
- [Adding a station](#adding-a-station)

## Running it

```cmd
OneLuaPro-<version>-x64\bin\lua.exe ..\tests\roundtrip.lua
```

The `lua.exe` that runs the script decides which distribution is tested: the one in the build directory, an unpacked ZIP archive or an installed one. A module that is loaded from another place is a failure. The scripts are not shipped.

The last lines must be `<n> stations, <n> skipped, 0 failed` and the name of the travel pass. The exit code is then 0, otherwise 1. A station is skipped if it cannot run on this computer: `excel` and `word` without Microsoft Office, `download` without Internet, `rs232`, the database servers and `cloud` without the options below. The pass shows the reason. `--skip <station>` leaves out a station, for example `--skip excel --skip word`. After a failure the trip goes on with the original packet, so one broken module does not affect the stations behind it.

`--rs232 <port> <port>` includes the station `rs232`. It needs two serial ports of the same computer, for example those of a USB adapter, that are connected with a null modem cable or adapter. Three wires are enough (RXD and TXD crossed, GND), because no handshake lines are used. The names of the ports are in the Device Manager:

```cmd
OneLuaPro-<version>-x64\bin\lua.exe ..\tests\roundtrip.lua --rs232 COM3 COM4
```

`--servers` includes the stations `postgres`, `mariadb`, `firebird` and `oracle`. A server is skipped if one of its environment variables is not set. They are the same as for the scripts in `checks` of the LuaSQL repository:

| Station | Environment variables | Also necessary |
| --- | --- | --- |
| `postgres` | `POSTGRES_TEST_HOST`, `_PORT`, `_NAME`, `_USER`, `_PASSWORD` | ODBC data source `luatest_pg` for the same database, with `BoolsAsChar=0` and `LFConversion=0` |
| `mariadb` | `MYSQL_TEST_HOST`, `_PORT`, `_NAME`, `_USER`, `_PASSWORD` | ODBC data source `luatest_mariadb` for the same database, with `CHARSET=utf8mb4` |
| `firebird` | `FIREBIRD_TEST_SOURCE`, `_USER`, `_PASSWORD` | Firebird 4 or later |
| `oracle` | `ORACLE_TEST_HOST`, `_PORT`, `_NAME`, `_USER`, `_PASSWORD` | Oracle Instant Client; without `ORACLE_TEST_PORT` the port is 1521 |

The user must be allowed to create tables. The stations create and delete tables whose names begin with `olp_roundtrip_`, so only one run at a time can use a database. The travel pass shows whether the connection is encrypted; this is only information. User names and passwords appear in it as `***`.

`--cloud` includes the station `cloud`. The packet travels to every service whose environment variables are set; the travel pass shows the way and the first missing variable of the other ones. The variables are the same as for the live tests of lcloud, described in `tests/README.txt` of its repository:

| Service | Environment variables |
| --- | --- |
| AWS S3 | `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_REGION`, `AWS_TEST_S3_URL` or `AWS_TEST_S3_BUCKET` |
| Azure Blob Storage | `AZURE_STORAGE_CONNECTION_STRING`, or `AZURE_TENANT_ID`, `AZURE_CLIENT_ID`, `AZURE_CLIENT_SECRET` and `AZURE_STORAGE_ACCOUNT`; always `AZURE_TEST_CONTAINER` |
| Google Cloud Storage | `GCS_HMAC_ACCESS_ID`, `GCS_HMAC_SECRET`, `GCS_TEST_URL` |

The account must be allowed to write, read, list and delete objects. Every visit uses a new folder `olp-roundtrip-<random>` with one object of a few kilobytes and removes it at the end. Only a crash or a broken connection can leave one behind. Keys, passwords and the connection string appear in the travel pass as `***`, names of buckets and containers do not.

The travel pass is a text file with the same content as the screen, `olp-roundtrip.txt` in the folder of `TEMP`, or the file given with `--pass <file>`. The name of a station is on the disk before the station starts. If `lua.exe` crashes, the last line names the station. `-v` adds the place in the source where an error was raised.

## Stations

| Station | What happens | Modules |
| --- | --- | --- |
| `settings` | Settings of the instrument as INI text, name with umlauts and emoji | inifile, luautf8 |
| `instrument` | A simulated SCPI instrument in a thread of its own is read over 4 TCP connections at the same time, the answers are parsed; before that, the waiting times of the sleep functions are measured | Lanes, LuaSocket, luv, LPeg, luasystem, lsleep |
| `rs232` | The same instrument at a serial port, read from a second one: first slowly with parity and two stop bits, then all readings with 115200 baud | librs232, Lanes, LPeg |
| `evaluate` | Smoothing, slope, Fourier transform; the results are known from mathematics | luaSGF, lcomplex |
| `repack` | JSON, YAML and XML, each JSON text is read by the other module, XML by LuaExpat and by Penlight; binary data as Base64 | lua-cjson, dkjson, lyaml, LuaExpat, Penlight, LuaSocket, lua-openssl |
| `sqlite` | SQLite file written with one module, read and copied with another one, which also calls a Lua function from SQL and functions of sqlean | luasql.sqlite3, lsqlite3, lua-openssl |
| `duckdb` | One file after the other as JSON, Parquet, Excel, GeoPackage and SQLite, each with another extension; full text search, similarity search, coordinates | luasql.duckdb, lsqlite3, dkjson, lua-cjson, lua-openssl |
| `postgres` | Tables written with LuaSQL, copied by DuckDB, read through ODBC; the server calculates a checksum and counts characters, as on the next three stations | luasql.postgres, luasql.duckdb, luasql.odbc, lua-openssl |
| `mariadb` | The same, read through ADO | luasql.mysql, luasql.duckdb, luasql.ado, LuaCOM, lua-openssl |
| `firebird` | Tables written and read with the same module | luasql.firebird, lua-openssl |
| `oracle` | Tables written and read with the same module | luasql.oci8, lua-openssl |
| `excel` | Excel opens a workbook of DuckDB, repeats the evaluation with its own functions and saves it for DuckDB | LuaCOM, luasql.duckdb |
| `word` | The measurement as text of a Word document, which is read without Word | LuaCOM, dkjson, lua-cjson, lua-openssl, lua-zlib |
| `seal` | Compression, AES-256 encryption and checksums, checked with published reference values and a function of Windows | dkjson, LuaSocket, lua-zlib, lua-openssl, luacrc32c, lua-ffi |
| `file` | File with umlauts and emoji in its name, written with `io`, found and read by other modules | LuaFileSystem, luv, luacrc32c |
| `cloud` | The file is uploaded to AWS S3, copied from there to Azure and on to Google Cloud Storage, and downloaded again; DuckDB reads every copy with its own network code | lcloud, Lua-cURL, luasql.duckdb, lua-openssl |
| `unpack` | The seal is opened, also the one of a packet that was sealed with Python and `openssl` | lua-openssl, lua-zlib, lua-cjson |
| `download` | The same file over HTTPS with three modules, checked with SHA-256; a wrong certificate has to be refused | Lua-cURL, LuaSec, luasql.duckdb, LuaSocket, lua-openssl |
| `goal` | Comparison with the original, colored messages | Penlight, mediator, say, lua-term |

The packet is in `tests/roundtrip/packet.lua`. It contains what often goes wrong: umlauts, emojis, an empty text, integers beyond 2^53, `1` beside `1.0`, numbers with 17 digits and all 256 bytes. Integers must stay integers and floats must stay floats, unless a station explicitly allows a loss.

DuckDB has 14 extensions. In the station `duckdb`, those that need a server (aws, azure, mysql_scanner, odbc_scanner, postgres_scanner) are only checked for being loaded. The stations `postgres`, `mariadb` and `cloud` use four of them. LuaSQL has a detailed test of its own for them, `checks/duckdb_extensions.lua`.

Excel and Word start invisibly, once for all visits of their station, and are closed at its end. Excel calculates with 15 digits, so the serial number travels as text. If one of them does not answer because it waits for the user, for example for an activation, the run stops there: end the process in the Task Manager, start the program once by hand and clear the message.

If the same library writes and reads, its errors can cancel each other out. Therefore a station reads with another module than the one that wrote, or compares with values from outside.

These losses are known and avoided by the packet:

- lua-cjson writes 14 digits by default, and `1.0` as `1`.
- Oracle stores an empty text as NULL and keeps only 15 digits of a float that is bound to a placeholder. The station `oracle` restores the empty text and sends floats as text.
- lyaml refuses to dump a text that is not valid UTF-8. Binary data must be packed as Base64.

## Trial with a damaged packet

A test that always says `ok` is worthless. Therefore every station runs again after it has passed: once more without damage, to show that it can be repeated, and then once for each place where data goes from one module to the next. Each time the data is damaged at one of these places: one bit of a text or a file, or one value of a table. Excel and Word only get damaged values and no damaged files, because they could ask the user what to do. The station has to report an error every time. The pass shows the number of `damages noticed`; a damage that nobody notices is a failure.

## Adding a station

Create `tests/roundtrip/stations/<name>.lua` and add `<name>` to `STATIONS` in `tests/roundtrip.lua`. The file returns a table:

```lua
local compare = require "roundtrip.compare"

return {
   modules = { "example" },       -- names for require
   input = "measurement",         -- form of the packet at the start
   output = "measurement",        -- form of the packet at the end

   run = function(measurement, trip)
      local example = require "example"
      local text = trip:handover("text of example", example.write(measurement))
      return example.read(text)
   end,
}
```

- The forms are `settings`, `readings`, `measurement` and `sealed`, described in `packet.lua`. The script compares the result with the known form. Only `sealed` is different every time, so a station that delivers it checks it itself.
- Load the modules under test inside `run`. A module that is missing then fails only its own station.
- `trip:handover(name, value)` returns the value, or the damaged one during the trial. Use it wherever data goes from one module to another. A text whose order or layout may vary needs a third argument, a piece of its content: the damage then hits the last character of this piece, wherever it occurs, and not a place without meaning. `trip:handoverFile(name, path, piece)` does the same for the content of a file.
- `trip.known` has all forms with the right values, `trip.root` is the folder of the distribution.
- `trip:file(name)` returns the path of a temporary file. It is deleted when the visit is over.
- `trip:skip(reason)` leaves a station that cannot run on this computer.
- `trip:note(text)` adds a remark to the line of the station. `trip:secret(text)` replaces a text, such as a password, by `***` in all messages.
- The function `finish` in the table, if there is one, runs after the last visit, for example to close a program.
- `compare.same(step, got, known, options)` raises an error with the first difference.
