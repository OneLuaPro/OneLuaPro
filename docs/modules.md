# Tests of single modules

`tests/modules.lua` tests what cannot take part in the [round trip](roundtrip.md): modules that transport no data, programs, the extensions for editors, and `luazipfile`, which packs whole folders. It also loads every module of the distribution and reports packages without a test.

- [Running it](#running-it)
- [Tests](#tests)
- [Adding a test](#adding-a-test)

## Running it

```cmd
OneLuaPro-<version>-x64\bin\lua.exe ..\tests\modules.lua
```

The `lua.exe` that runs the script decides which distribution is tested. A module that is loaded from another place is a failure. The scripts are not shipped.

The last line must be `<n> tests, 0 failed`. The exit code is then 0, otherwise 1. Every test runs in a process of its own: a crash fails only this test and is shown with its code, for example `exit code 0xC0000005`. A name as parameter runs only this test, and `-v` shows its whole message:

```cmd
OneLuaPro-<version>-x64\bin\lua.exe ..\tests\modules.lua -v wxlua
```

No device, driver or server is necessary. Temporary files are in a folder `olp-modules-Größe-<n>` in the folder of `TEMP` and are removed after each test. The umlauts in its name are intended, because all programs must cope with them.

## Tests

| Test | What happens |
| --- | --- |
| `coverage` | Every package with `KIND COMPONENT` in `packages/*.cmake` must be used by a station of the round trip or by a test here. |
| `loading` | `require` for all names in `REQUIRE` of these packages, including all modules of Penlight and all drivers of LuaSQL, one process for each package |
| `lua` | `lua.exe`, `luac.exe` and `wlua.exe`, with umlauts and emoji in parameters and file names |
| `luacheck`, `ldoc`, `busted` | The programs work on small files; `luacheck` and `busted` also have to report an error, `luacheck` must know the syntax of Lua 5.5 |
| `luassert`, `lunit`, `cliargs` | A right and a wrong case each |
| `luazipfile` | A folder with umlauts and emoji in its names is packed, listed, read and extracted again. The checksums in the archive are compared with those of lua-zlib. Existing files are not replaced, and a misspelled option is an error. |
| `distro` | Version of the distribution; if there is a `chksum.dll`, its checksums can be read and it does not list itself. DistroCheck compares them with the files. |
| `wxlua` | An invisible window with text and a picture. A thread of Lanes sends it a message through wxLanesBridge. A message to the closed window is refused. |
| `luaping` | `127.0.0.1` answers and has a round trip time, a name that does not exist is an error |
| `moonusb` | List of the USB devices, no device is opened |
| `lua4882`, `luadaqmx` | A device that does not exist gives an error message, with and without the driver of NI |
| `editors` | The files of ZeroBrane Studio and of the extensions for VS Code are complete. The programs are not started. |

`luadaqmx` and `luasql.oci8` need software of other manufacturers. If it is missing, `require` has to fail with their own clear message. The test `loading` accepts exactly this message and shows it.

## Adding a test

A module that reads, writes, transports or computes data belongs into the [round trip](roundtrip.md#adding-a-station). For all others create `tests/modules/<name>.lua` and add `<name>` to `TESTS` in `tests/modules.lua`. The file returns a table:

```lua
local compare = require "roundtrip.compare"

return {
   covers = { "example" },        -- names of the packages in olp_package()

   run = function(test)
      local example = test.load "example"
      compare.same("sum", example.add(1, 2), 3)
      return "version " .. example._VERSION
   end,
}
```

- An error fails the test. The result of `run` is a short text for the line of the test.
- `test.load(module)` is `require` with a check that the module belongs to the distribution.
- `test.run(program, ...)` runs `bin\<program>.exe` and returns its output and its exit code.
- `test.file(name, content)` creates a file in the temporary folder and returns its path, without `content` only the path. `test.read(path)` returns the content of a file.
- `test.root` is the folder of the distribution, with a separator at the end.
