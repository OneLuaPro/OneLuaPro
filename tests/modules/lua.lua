-- The programs of Lua itself: lua.exe, luac.exe and wlua.exe.

local compare = require "roundtrip.compare"
local check = compare.check

local TEXT = "Größe Ω 😀"

return {
   covers = { "Lua" },

   run = function(test)
      local version = test.run("lua", "-v"):match("^Lua (%d+%.%d+%.%d+)")
      check(version, "lua -v does not show a version")
      check(version:find(_VERSION:match("[%d.]+$"), 1, true) == 1,
            "lua -v shows version " .. version)

      -- a parameter and the name of a script with special characters
      local script = test.file(TEXT .. ".lua",
         "io.write(arg[1], '|', #arg) os.exit(3)")
      local output, code = test.run("lua", script, TEXT)
      compare.same("output of lua.exe", output, TEXT .. "|1")
      compare.same("exit code of lua.exe", code, 3)

      -- luac.exe checks and compiles, lua.exe runs the result
      local source = test.file("source.lua",
         "local a <const> = 6 io.write(a * 7, ' " .. TEXT .. "')")
      local compiled = test.file "compiled.luac"
      output, code = test.run("luac", "-s", "-o", compiled, source)
      compare.same("exit code of luac.exe", code, 0)
      compare.same("output of luac.exe", output, "")
      compare.same("start of the compiled file", test.read(compiled):sub(1, 4),
                   "\27Lua")
      compare.same("output of the compiled file",
                   (test.run("lua", compiled)), "42 " .. TEXT)
      local _, bad = test.run("luac", "-p", test.file("bad.lua", "local = 1"))
      compare.same("exit code of luac.exe after an error", bad, 1)

      -- wlua.exe has no console
      local result = test.file "result.txt"
      test.run("wlua", test.file("window.lua", [[
         local file = assert(io.open(arg[1], "wb"))
         file:write(arg[2])
         file:close()]]), result, TEXT)
      compare.same("file of wlua.exe", test.read(result), TEXT)
      return "lua.exe " .. version .. ", luac.exe, wlua.exe"
   end,
}
