-- update-sources.lua
--
-- Where update-check.lua finds the original of a package. Only exceptions are
-- listed here. Without an entry the original is
--   - for a fork of OneLuaPro the repository it was forked from,
--   - for all other packages the repository in packages/*.cmake.
--
-- The key is the name of the package in olp_package(). Fields:
--
--   own       true: our own work, there is no original
--   releases  Repository whose tags are compared with our version
--   tags      Beginning of the names of these tags, if it is not the same as
--             in our version
--   commits   Repository without releases, whose commits are compared
--   after     with commits: the last commit that we have taken over. Change
--             it with every update.
--   page      Web page that shows the newest version, to be checked by hand
--   seen      with page: the newest version there that we have looked at, if
--             our version has other numbers
--   hold      Why we stay with our series of versions. A version of a newer
--             series is then listed as postponed.
--
-- Software that is part of a package and has no package file of its own:
--
--   part_of   Name of the package
--   file      File in the repository of the package that contains the version
--   pattern   Lua pattern that finds the version in this file
--   version   Function that converts it, if it is not written like 1.2.3

return {
   -- our own work
   distro = { own = true },
   lcloud = { own = true },
   lua4882 = { own = true },
   luaSGF = { own = true },
   luacrc32c = { own = true },
   luadaqmx = { own = true },
   luaping = { own = true },
   luazipfile = { own = true },
   wxLanesBridge = { own = true },

   -- repositories of OneLuaPro that are not a fork on GitHub
   Lua = { releases = "lua/lua" },
   LPeg = { commits = "roberto-ieru/LPeg", after = "759d3d7" },
   libressl = { releases = "libressl/portable" },
   ["postgres-connector-c"] = {
      releases = "postgres/postgres", tags = "REL_",
      hold = "libpq 18 is enough, PostgreSQL supports it until 2030",
   },
   ["vscode-lua-cmake"] = { releases = "LuaLS/vscode-lua" },

   -- not on GitHub
   bzip2 = { page = "https://sourceware.org/bzip2/" },
   ["ca-bundle"] = { page = "https://curl.se/docs/caextract.html" },
   dkjson = { page = "https://luarocks.org/modules/dhkolf/dkjson" },
   ["instantclient-sdk"] = {
      page = "https://www.oracle.com/database/technologies/instant-client/"
         .. "winx64-64-downloads.html",
   },
   lcomplex = {
      page = "https://web.tecgraf.puc-rio.br/~lhf/ftp/lua/", seen = "102",
   },
   -- the repository on GitHub is only a mirror
   libtiff = { page = "https://gitlab.com/libtiff/libtiff/-/tags" },
   lsqlite3 = { page = "https://lua.sqlite.org/" },

   -- newer versions do not fit yet
   gdal = {
      hold = "DuckDB 1.5 does not compile with GDAL 3.10 or later",
   },
   libuv = {
      hold = "1.53.0 breaks synchronous pipes (libuv issue 5312) and"
         .. " Windows 7",
   },
   wil = { hold = "newer versions need C++17, the Azure SDK uses C++14" },
   wxWidgets = { hold = "wxLua has to be adapted to 3.4 first" },

   -- parts of packages
   SQLite = {
      part_of = "sqlean", file = "CMakeLists.txt",
      pattern = 'set%(SQLITE_VERSION "(%d+)"',
      version = function(number)         -- 3550100 is 3.55.1
         number = math.tointeger(number)
         return ("%d.%d.%d"):format(number // 1000000, number // 10000 % 100,
                                    number // 100 % 100)
      end,
      releases = "sqlite/sqlite", tags = "version-",
   },
}
