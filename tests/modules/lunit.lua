-- A test case of lunit with a test that passes and one that fails.

local compare = require "roundtrip.compare"

return {
   covers = { "lunit" },

   run = function(test)
      local lunit = test.load "lunit"
      local case = lunit.TEST_CASE "roundtrip"
      function case.test_good() lunit.assert_equal("Ω", "Ω") end
      function case.test_bad() lunit.assert_equal(1, 2, "Größe") end
      local failure
      lunit.setrunner {
         fail = function(name, _, _, message) failure = { name, message } end,
      }
      local stats = lunit.run()
      compare.same("passed tests", stats.passed, 1)
      compare.same("failed tests", stats.failed, 1)
      compare.same("errors", stats.errors, 0)
      compare.same("failed test", failure, { "roundtrip.test_bad", "Größe" })
      return "a passed and a failed test"
   end,
}
