-- busted.exe with a test that passes and one that fails.

local compare = require "roundtrip.compare"
local check = compare.check

local SPEC = [[
describe("Größe Ω 😀", function()
   local value
   before_each(function() value = { 1, { "Ω" } } end)
   it("passes", function() assert.are.same({ 1, { "Ω" } }, value) end)
   it("is second", function() assert.are.equal(%d, #value) end)
end)
]]

return {
   covers = { "busted" },

   run = function(test)
      local function run(name, content)
         return test.run("busted", "--output=TAP",
                         test.file(name .. " Ω_spec.lua", content))
      end
      local output, code = run("gut", SPEC:format(2))
      compare.same("exit code of a good test", code, 0)
      check(output:find("ok 2 - Größe Ω 😀 is second", 1, true),
            "unexpected output: " .. output)
      check(not output:find("not ok", 1, true), "a good test fails")

      output, code = run("schlecht", SPEC:format(3))
      compare.same("exit code of a bad test", code, 1)
      check(output:find("not ok 2 - Größe Ω 😀 is second", 1, true),
            "unexpected output: " .. output)
      return "busted.exe reports a passed and a failed test"
   end,
}
