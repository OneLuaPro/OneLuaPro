-- The assertions of luassert, without busted.

local compare = require "roundtrip.compare"
local check = compare.check

return {
   covers = { "luassert" },

   run = function(test)
      local luassert = test.load "luassert"
      luassert.are.same({ 1, { x = "Ω" } }, { 1, { x = "Ω" } })
      luassert.is_not.equal({}, {})
      luassert.has_error(function() error("Ω", 0) end, "Ω")
      local ok, err = pcall(luassert.are.same, { 1, { x = "Ω" } },
                            { 1, { x = "😀" } })
      check(not ok, "different tables are the same")
      check(tostring(err):find("Expected objects to be the same", 1, true),
            "unexpected message: " .. tostring(err))

      local spy = test.load("luassert.spy").new(function(x) return x + 1 end)
      compare.same("result of a spy", spy(1), 2)
      luassert.spy(spy).was.called_with(1)
      return tostring(luassert._VERSION)
   end,
}
