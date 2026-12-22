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

The last lines must be `<n> stations, 0 failed` and the name of the travel pass. The exit code is then 0, otherwise 1. After a failure the trip goes on with the original packet, so one broken module does not affect the stations behind it.

The travel pass is a text file with the same content as the screen, `olp-roundtrip.txt` in the folder of `TEMP`, or the file given with `--pass <file>`. The name of a station is on the disk before the station starts. If `lua.exe` crashes, the last line names the station. `-v` adds the place in the source where an error was raised.

## Stations

| Station | What happens | Modules |
| --- | --- | --- |
| `settings` | Settings of the instrument as INI text, name with umlauts and emoji | inifile, luautf8 |
| `instrument` | A simulated SCPI instrument in a thread of its own is read over 4 TCP connections at the same time, the answers are parsed | Lanes, LuaSocket, luv, LPeg, luasystem, lsleep |
| `evaluate` | Smoothing, slope, Fourier transform; the results are known from mathematics | luaSGF, lcomplex |
| `repack` | JSON, YAML and XML, each JSON text is read by the other module; binary data as Base64 | lua-cjson, dkjson, lyaml, Penlight, LuaSocket, lua-openssl |
| `seal` | Compression, AES-256 encryption and checksums, checked with published reference values and a function of Windows | dkjson, LuaSocket, lua-zlib, lua-openssl, luacrc32c, lua-ffi |
| `file` | File with umlauts and emoji in its name, written with `io`, found and read by other modules | LuaFileSystem, luv, luacrc32c |
| `unpack` | The seal is opened, also the one of a packet that was sealed with Python and `openssl` | lua-openssl, lua-zlib, lua-cjson |
| `goal` | Comparison with the original, colored messages | Penlight, mediator, say, lua-term |

The packet is in `tests/roundtrip/packet.lua`. It contains what often goes wrong: umlauts, emojis, an empty text, integers beyond 2^53, `1` beside `1.0`, numbers with 17 digits and all 256 bytes. Integers must stay integers and floats must stay floats, unless a station explicitly allows a loss.

If the same library writes and reads, its errors can cancel each other out. Therefore a station reads with another module than the one that wrote, or compares with values from outside.

These losses are known and avoided by the packet:

- lua-cjson writes 14 digits by default, and `1.0` as `1`.
- lyaml cuts a text at a zero byte when it loads it, and crashes when it dumps a text that is not valid UTF-8. Binary data must be packed as Base64.
- luaSGF returns the first values of a derivative with the wrong sign (`apply` with the default boundary). `apply_valid` is right.

## Trial with a damaged packet

A test that always says `ok` is worthless. Therefore every station runs again after it has passed: once more without damage, to show that it can be repeated, and then once for each place where data goes from one module to the next. Each time the data is damaged at one of these places: one bit of a text or one value of a table. The station has to report an error every time. The pass shows the number of `damages noticed`; a damage that nobody notices is a failure.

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
- `trip:handover(name, value)` returns the value, or the damaged one during the trial. Use it wherever data goes from one module to another. A text whose order or layout may vary needs a third argument, a piece of its content: the damage then hits the last character of this piece and not a place without meaning.
- `trip.known` has all forms with the right values, `trip.folder` is a folder for temporary files. Remove them, also after an error.
- `compare.same(step, got, known, options)` raises an error with the first difference.
