-- luacheck.exe with a good file and one with an unused variable.

local compare = require "roundtrip.compare"
local check = compare.check

return {
   covers = { "luacheck" },

   run = function(test)
      local good = test.file("gut Ω 😀.lua",
                             "local a <const> = 1\nprint(a)\n")
      local output, code = test.run("luacheck", "--no-config", "--no-color",
                                    good)
      compare.same("exit code for a good file", code, 0)
      check(output:find("0 warnings / 0 errors in 1 file", 1, true),
            "unexpected output: " .. output)

      local bad = test.file("schlecht Ω 😀.lua", "local unused = 1\n")
      output, code = test.run("luacheck", "--no-config", "--no-color", bad)
      compare.same("exit code for a warning", code, 1)
      check(output:find("unused variable 'unused'", 1, true),
            "unexpected output: " .. output)
      return "luacheck.exe finds an unused variable"
   end,
}
