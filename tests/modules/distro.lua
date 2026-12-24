-- The version of the distribution and the list of its checksums.

local lfs = require "lfs"
local compare = require "roundtrip.compare"
local check = compare.check

return {
   covers = { "distro" },

   run = function(test)
      local distro = test.load "distro"
      local version = tostring(distro._VERSION)
      check(version:find("^OneLuaPro " .. _VERSION:match("[%d.]+$")
                         :gsub("%.", "%%.")), "unexpected version " .. version)

      -- DistroCheck compares them with the files, here they are only read
      local core = test.load "distro.core"
      local path = test.root .. "chksum.dll"
      if not lfs.attributes(path) then return version .. ", no chksum.dll" end
      local hashes = check(core.getHashes(path, true))
      local count = 0
      for file, hash in pairs(hashes) do
         check(tostring(hash):find("^%x+$") and #hash == 64,
               "no SHA-256 for " .. tostring(file))
         count = count + 1
      end
      check(count > 0, "chksum.dll is empty")
      -- it would never match, DistroCheck would always report a difference
      check(not hashes["chksum.dll"], "chksum.dll contains its own checksum")
      return ("%s, %d checksums"):format(version, count)
   end,
}
