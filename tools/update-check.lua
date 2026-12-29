-- update-check.lua
--
-- Compares the versions of all packages with their originals and lists what
-- is new there.
--
--   lua update-check.lua [-v] [<package>]...
--
-- The versions are read from packages/*.cmake. Forks are compared with the
-- commits of the original repository, all other packages with its releases.
-- Exceptions are in update-sources.lua.
--
-- The GitHub token is read from the environment variable GITHUB_TOKEN. The
-- script only reads. docs/tools.md describes how to use it.
--
-- Exit code: 0 = everything was checked, 1 = something could not be checked.

local argparse = require "argparse"
local lfs = require "lfs"
local mime = require "mime"

local here = arg[0]:match "^(.*)[/\\]" or "."
package.path = here .. "/?.lua;" .. package.path
local github = require "github" "update-check"
local reviews = require "fork-reviews"
local sources = require "update-sources"

local OUR_FORKS = "^OneLuaPro/"

local parser = argparse("update-check.lua",
   "Lists what is new in the originals of the packages.")
parser:argument("package", "Check only this package, for example luasec."
   .. " Without a name all packages are checked."):args "*"
parser:flag("-v --verbose", "List the new commits, not only their number.")
local args = parser:parse()

-------------------------------------------------------------------------------
-- Packages

-- Returns a list of { name, version, repository } from the package files.
-- repository is nil if a package is not built from GitHub.
local function readPackages()
   local folder = here .. "/../packages"
   local list = {}
   for fileName in lfs.dir(folder) do
      if fileName:find "%.cmake$" then
         local file = assert(io.open(folder .. "/" .. fileName))
         local text = ("\n" .. file:read "a"):gsub("\n%s*#[^\n]*", "")
         file:close()

         local values, repositories = {}, {}
         for name, value in text:gmatch '\n%s*set%(([%w_]+)%s+"([^"\n]*)"' do
            values[name] = value
         end
         for url, name in text:gmatch
            'GIT_REPOSITORY%s+(%S+)%s+GIT_TAG%s+"?%${([%w_]+)}' do
            repositories[name] = url:gsub("%.git$", "")
                                    :match "^https://github%.com/(.+)$"
         end
         for name, rest in text:gmatch "\n%s*olp_package%((%S+)([^\n]*)" do
            local variable = rest:match 'VERSION%s+"?%${([%w_]+)}'
            local version = values[variable]
            if not version then
               github.quit(("no version of %s in packages/%s")
                           :format(name, fileName))
            end
            list[#list + 1] = {
               name = name, version = version,
               repository = repositories[variable],
            }
         end
      end
   end
   return list
end

local packages, byName = readPackages(), {}
for _, package in ipairs(packages) do byName[package.name] = package end

for name, source in pairs(sources) do
   if source.part_of then
      packages[#packages + 1] = { name = name, whole = byName[source.part_of] }
      byName[name] = packages[#packages]
   end
   if not byName[source.part_of or name] then
      github.quit("unknown package in update-sources.lua: " .. name)
   end
end

if #args.package > 0 then
   local wanted = {}
   for _, name in ipairs(args.package) do
      local found
      for _, package in ipairs(packages) do
         if package.name:lower() == name:lower() then found = package end
      end
      if not found then github.quit("unknown package: " .. name) end
      wanted[found.name] = found
   end
   packages = {}
   for _, package in pairs(wanted) do packages[#packages + 1] = package end
end
table.sort(packages, function(a, b)
   return a.name:lower() < b.name:lower()
end)

-------------------------------------------------------------------------------
-- Report

-- the sections in their order
local new, commits, postponed = {}, {}, {}
local byHand, failed = {}, {}

-- only names
local current, own = {}, {}

local function add(section, package, text, ...)
   local lines = { ("  %-26s %s"):format(package.name, text) }
   for _, line in ipairs { ... } do
      lines[#lines + 1] = (" "):rep(29) .. line
   end
   section[#section + 1] = table.concat(lines, "\n")
end

local function printSection(title, section)
   if #section > 0 then
      print("\n" .. title .. "\n")
      print(table.concat(section, "\n"))
   end
end

local function printNames(title, names)
   if #names == 0 then return end
   local lines, line = {}, " "
   for index, name in ipairs(names) do
      if index < #names then name = name .. "," end
      if #line + 1 + #name > 78 then
         lines[#lines + 1] = line
         line = " "
      end
      line = line .. " " .. name
   end
   lines[#lines + 1] = line
   printSection(title, lines)
end

-------------------------------------------------------------------------------
-- Releases

-- Returns the numbers of a version such as 1.2.3 or 1_2_3 as a list, or nil
-- if there is something else in it, for example in 2.4.0-rc1.
local function getNumbers(version)
   if not ("." .. version):gsub("_", "."):find "^[.%d]+$" then return end
   local numbers = {}
   for part in version:gmatch "%d+" do
      numbers[#numbers + 1] = math.tointeger(part)
   end
   return #numbers > 0 and numbers or nil
end

local function isNewer(a, b)
   for index = 1, math.max(#a, #b) do
      local x, y = a[index] or 0, b[index] or 0
      if x ~= y then return x > y end
   end
   return false
end

-- Versions belong to the same series if only the last number is different.
local function isSameSeries(a, b)
   for index = 1, math.max(1, #b - 1) do
      if a[index] ~= b[index] then return false end
   end
   return true
end

-- Compares the version of a package with the tags of a repository.
local function checkReleases(package, repository, source)
   -- our own tags end with -<number> or -<number>-g<commit>
   local version = package.version
   if package.repository ~= repository then
      version = version:gsub("%-g%x+$", ""):gsub("%-%d+$", "")
   end
   local start, rest = version:match "^(%D*)(.*)$"
   start = source.tags or start
   local ours = getNumbers(rest)
   if not ours then
      add(failed, package, "version not understood: " .. package.version)
      return
   end

   -- GitHub returns all tags that begin with the given text
   local refs, message = github.get(("/repos/%s/git/matching-refs/tags%s")
      :format(repository, start ~= "" and "/" .. start or ""))
   if not refs then
      add(failed, package, message)
      return
   end
   local newest, inSeries, known
   for _, ref in ipairs(refs) do
      local tag = ref.ref:gsub("^refs/tags/", "")
      local numbers = tag:sub(1, #start) == start
                      and getNumbers(tag:sub(#start + 1))
      if numbers then
         local entry = { tag = tag, numbers = numbers }
         if isNewer(numbers, ours) then
            if not newest or isNewer(numbers, newest.numbers) then
               newest = entry
            end
            if isSameSeries(numbers, ours)
               and (not inSeries or isNewer(numbers, inSeries.numbers)) then
               inSeries = entry
            end
         elseif not isNewer(ours, numbers) then
            known = entry
         end
      end
   end
   if not known then
      add(failed, package, ("%s has no tag for our version %s")
                           :format(repository, package.version))
      return
   end

   local function report(section, entry, ...)
      add(section, package, package.version .. " -> " .. entry.tag,
          ("https://github.com/%s/compare/%s...%s")
          :format(repository, known.tag, entry.tag), ...)
   end
   if not newest then
      current[#current + 1] = package.name
   elseif inSeries == newest then
      report(new, newest)
   elseif source.hold then
      if inSeries then report(new, inSeries) end
      report(postponed, newest, "Reason: " .. source.hold)
   elseif inSeries then
      report(new, newest, "in our series: " .. inSeries.tag)
   else
      report(new, newest)
   end
end

-------------------------------------------------------------------------------
-- Commits

-- Compares two states of a repository. Commits that are older than our last
-- review were seen and left out on purpose.
local function checkCommits(package, repository, range, original)
   local list, message = github.getCommits(repository, range)
   if not list then
      add(failed, package, message)
      return
   end
   local review = reviews[repository] or ""
   local unknown, last, lines = 0, "", {}
   for _, item in ipairs(list) do
      local date = item.commit.committer.date:sub(1, 10)
      if date >= review then
         unknown = unknown + 1
         if date > last then last = date end
         lines[#lines + 1] = ("%s  %s  %s"):format(date, item.sha:sub(1, 7),
            (item.commit.message:match "^[^\r\n]*":gsub("%c", " ")))
      end
   end
   if unknown == 0 then
      current[#current + 1] = package.name
      return
   end
   if not args.verbose then lines = {} end
   table.insert(lines, 1, ("https://github.com/%s/compare/%s")
                          :format(repository, range))
   add(commits, package,
       ("%d new %s in %s, last %s"):format(unknown,
          unknown == 1 and "commit" or "commits", original, last),
       table.unpack(lines))
end

local function checkFork(package)
   local fork, message = github.get("/repos/" .. package.repository)
   if not fork then
      add(failed, package, message)
   elseif not fork.parent then
      add(failed, package, package.repository
          .. " is not a fork, its original is missing in update-sources.lua")
   else
      -- the name of our tag can be a description that only git understands
      local ours = package.version:match "%-g(%x+)$" or package.version
      checkCommits(package, package.repository, ("%s...%s:%s")
         :format(github.escape(ours), fork.parent.owner.login,
                 github.escape(fork.parent.default_branch)),
         fork.parent.full_name)
   end
end

-------------------------------------------------------------------------------
-- Parts of packages

-- Reads the version of a part from the repository of its package.
local function readPart(package, source)
   local whole = package.whole
   local file, message = github.get(("/repos/%s/contents/%s?ref=%s")
      :format(whole.repository, source.file, github.escape(whole.version)))
   if not file then return nil, message end
   local text = mime.unb64(file.content)
   local version = text and text:match(source.pattern)
   if not version then
      return nil, ("no version in %s of %s"):format(source.file,
                                                    whole.repository)
   end
   return source.version and source.version(version) or version
end

-------------------------------------------------------------------------------

local function check(package)
   local source = sources[package.name] or {}
   if source.part_of then
      local message
      package.version, message = readPart(package, source)
      if not package.version then
         add(failed, package, message)
         return
      end
   end
   if source.own then
      own[#own + 1] = package.name
   elseif source.page then
      add(byHand, package, package.version .. (source.seen
          and ", newest original so far: " .. source.seen or ""), source.page)
   elseif source.releases then
      checkReleases(package, source.releases, source)
   elseif source.commits then
      local original, message = github.get("/repos/" .. source.commits)
      if original then
         checkCommits(package, source.commits, ("%s...%s"):format(source.after,
            github.escape(original.default_branch)), source.commits)
      else
         add(failed, package, message)
      end
   elseif not package.repository then
      add(failed, package, "not on GitHub, its page is missing in"
          .. " update-sources.lua")
   elseif package.repository:find(OUR_FORKS) then
      checkFork(package)
   else
      checkReleases(package, package.repository, source)
   end
end

for index, package in ipairs(packages) do
   io.stderr:write(("\r%d of %d"):format(index, #packages))
   io.stderr:flush()
   check(package)
end
io.stderr:write("\r", (" "):rep(20), "\r")
io.stderr:flush()

print(("%d %s checked on %s"):format(#packages,
   #packages == 1 and "package" or "packages", os.date "%Y-%m-%d"))
printSection("NEW RELEASES", new)
printSection("NEW COMMITS IN THE ORIGINALS OF OUR FORKS", commits)
printSection("POSTPONED", postponed)
printSection("PLEASE CHECK BY HAND", byHand)
printSection("COULD NOT BE CHECKED", failed)
printNames("UP TO DATE", current)
printNames("OUR OWN WORK WITHOUT AN ORIGINAL", own)
os.exit(#failed == 0 and 0 or 1)
