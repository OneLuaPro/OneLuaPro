-- luacheck.exe with good files, an unused variable and the rules of Lua 5.5.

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

      local new = test.file("neu Ω 😀.lua", [[
global <const> print

local function count(...args)
   return args.n
end

print(count(1, 2))
]])
      output, code = test.run("luacheck", "--no-config", "--no-color", new)
      compare.same("exit code for the syntax of Lua 5.5", code, 0)
      check(output:find("0 warnings / 0 errors in 1 file", 1, true),
            "unexpected output: " .. output)

      local loop = test.file("schleife Ω 😀.lua",
                             "for i = 1, 2 do i = i + 1 print(i) end\n")
      output, code = test.run("luacheck", "--no-config", "--no-color", loop)
      compare.same("exit code for a loop variable", code, 1)
      check(output:find("setting loop control variable 'i'", 1, true),
            "unexpected output: " .. output)
      return "luacheck.exe finds mistakes and knows Lua 5.5"
   end,
}
