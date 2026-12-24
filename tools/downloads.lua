-- downloads.lua
--
-- Shows how often the releases of OneLuaPro were downloaded from GitHub.
--
--   lua downloads.lua [<version>]
--
-- Without a version the script shows a table of all releases, with a version
-- such as 5.5.1.0 every file of this release.
--
-- No GitHub token is necessary. docs/tools.md describes how to use the
-- script.

local REPOSITORY = "OneLuaPro/OneLuaPro"
local TYPES = { "exe", "msi", "zip" }   -- columns of the table

local argparse = require "argparse"

local here = arg[0]:match "^(.*)[/\\]" or "."
package.path = here .. "/?.lua;" .. package.path
local github = require "github"("downloads", true)

local parser = argparse("downloads.lua",
   "Shows how often the releases of OneLuaPro were downloaded.")
parser:argument("version", "Show every file of this release, for example"
   .. " 5.5.1.0, instead of the table of all releases.")
   :args "?"
   :convert(function(text)
      local version = text:match "^v?(%d+%.%d+%.%d+%.%d+)$"
      if version then return version end
      return nil, "the version must have the form 5.5.1.0: " .. text
   end)
local version = parser:parse().version

-- the newest release comes first
local releases = github.must(
   github.getAll("/repos/" .. REPOSITORY .. "/releases"))

if version then
   for _, release in ipairs(releases) do
      if release.tag_name == "v" .. version then
         print(("%s, published %s\n"):format(release.name,
                                             release.published_at:sub(1, 10)))
         for _, asset in ipairs(release.assets) do
            print(("%7d  %s"):format(asset.download_count, asset.name))
         end
         return
      end
   end
   github.quit("there is no release " .. version)
end

local ROW = "%-10s  %-10s" .. ("%7s"):rep(#TYPES) .. "%8s"

local function printRow(name, date, counts)
   local cells, total = {}, 0
   for index, type in ipairs(TYPES) do
      cells[index] = ("%d"):format(counts[type])
      total = total + counts[type]
   end
   cells[#cells + 1] = ("%d"):format(total)
   print(ROW:format(name, date, table.unpack(cells)))
end

local function newCounts()
   local counts = {}
   for _, type in ipairs(TYPES) do counts[type] = 0 end
   return counts
end

local titles = table.move(TYPES, 1, #TYPES, 1, {})
titles[#titles + 1] = "Total"
print(ROW:format("Release", "Date", table.unpack(titles)))

local sums = newCounts()
for _, release in ipairs(releases) do
   local counts = newCounts()
   for _, asset in ipairs(release.assets) do
      -- checksum files are left out
      local type = asset.name:match "%.(%w+)$"
      if counts[type] then
         counts[type] = counts[type] + asset.download_count
         sums[type] = sums[type] + asset.download_count
      end
   end
   printRow(release.tag_name:match "^v?(.*)$",
            release.published_at:sub(1, 10), counts)
end
printRow("Total", "", sums)
