-- cliargs reads a command line and refuses a wrong one.

local compare = require "roundtrip.compare"

return {
   covers = { "cliargs" },

   run = function(test)
      local cli = test.load "cliargs"
      cli:set_name("example")
      cli:argument("OUTPUT", "path of the file")
      cli:option("-c, --compress=FILTER", "filter", "gzip")
      cli:flag("-d", "debug mode")
      -- true: use the module once more
      local result = cli:parse({ "-d", "--compress=Größe", "Ω.txt" }, true)
      compare.same("command line", result,
                   { OUTPUT = "Ω.txt", c = "Größe", compress = "Größe",
                     d = true })
      local wrong, message = cli:parse({ "--unknown", "Ω.txt" }, true)
      compare.same("wrong command line", wrong, nil)
      compare.same("type of the message", type(message), "string")
      return "version " .. cli.VERSION
   end,
}
