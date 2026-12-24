-- fork-tracker.lua
--
-- Lists the commits in all forks of a GitHub repository that the repository
-- does not have.
--
--   lua fork-tracker.lua [--since <YYYY-MM-DD>] <owner>/<name>
--
-- The script scans the whole fork network, from the original repository down
-- to forks of forks. It reports what is new since the last review, whose
-- date is in fork-reviews.lua. Without a date it reports all commits.
--
-- The GitHub token is read from the environment variable GITHUB_TOKEN. The
-- script only reads. docs/tools.md describes how to use it.

local argparse = require "argparse"

local here = arg[0]:match "^(.*)[/\\]" or "."
package.path = here .. "/?.lua;" .. package.path
local github = require "github" "fork-tracker"
local reviews = require "fork-reviews"

local parser = argparse("fork-tracker.lua",
   "Lists commits in the fork network that a GitHub repository does not have.")
parser:argument("repository", "Repository in the form owner/name.")
   :convert(github.repository)
parser:option("--since", "Only changes since this date, instead of the last"
   .. " review in fork-reviews.lua. \"all\" reports all commits.")
   :argname "<YYYY-MM-DD>"
   :convert(function(text)
      if text == "all" or text:match "^%d%d%d%d%-%d%d%-%d%d$" then
         return text
      end
      return nil, "the date must have the form YYYY-MM-DD: " .. text
   end)
local args = parser:parse()

local mine = github.must(github.get("/repos/" .. args.repository))

-- GitHub ignores the case of repository names
local function lastReview(repository)
   for name, date in pairs(reviews) do
      if name:lower() == repository:lower() then return date end
   end
end

local since = args.since or lastReview(mine.full_name)
if since == "all" then since = nil end

-- A counter on the screen, because a large network takes minutes. It is not
-- part of the output.
local checked, changed = 0, 0

local function showProgress()
   io.stderr:write(("\r%d repositories checked"):format(checked))
   io.stderr:flush()
end

local function say(text)
   io.stderr:write("\r", (" "):rep(40), "\r")
   io.stderr:flush()
   print(text)
   io.stdout:flush()
end

local function escape(branch)
   return (branch:gsub("[^%w%-%._~/]", function(char)
      return ("%%%02X"):format(char:byte())
   end))
end

-- Returns all commits of a comparison, oldest first, or nil and a message.
local function getCommits(range)
   local path = "/repos/" .. mine.full_name .. "/compare/" .. range
   local commits, page = {}, 1
   repeat
      local comparison, message = github.getPage(path, page)
      if not comparison then return nil, message end
      local part = comparison.commits
      table.move(part, 1, #part, #commits + 1, commits)
      page = page + 1
   until #part == 0 or #commits >= comparison.total_commits
   return commits
end

-- Forks share most of their commits, so each one is reported only once, for
-- the first repository that has it. The original repository comes first.
local reported = {}

local function report(repo, parent)
   if repo.full_name == mine.full_name then return end
   checked = checked + 1
   showProgress()
   -- a date is less than every time stamp of the same day
   if type(repo.pushed_at) ~= "string"
      or since and repo.pushed_at < since then
      return                    -- never pushed to, or not since the review
   end

   local lines = {}
   local function add(format, ...)
      lines[#lines + 1] = format:format(...)
   end

   add("\n%s%s, pushed %s", repo.full_name,
       parent and " (fork of " .. parent .. ")" or "",
       repo.pushed_at:sub(1, 10))
   local range = ("%s:%s...%s:%s"):format(
      mine.owner.login, escape(mine.default_branch),
      repo.owner.login, escape(repo.default_branch))
   local commits, message = getCommits(range)
   if not commits then
      changed = changed + 1
      add("   cannot be compared: %s", message)
      say(table.concat(lines, "\n"))
      return
   end

   local new, older = 0, 0
   for _, item in ipairs(commits) do
      if not reported[item.sha] then
         reported[item.sha] = true
         local date = item.commit.committer.date
         if since and date < since then
            older = older + 1
         else
            new = new + 1
            local subject = item.commit.message:match "^[^\r\n]*"
            add("   %s  %s  %s", date:sub(1, 10), item.sha:sub(1, 7),
                (subject:gsub("%c", " ")))
         end
      end
   end
   if new == 0 and not since then return end

   changed = changed + 1
   if new == 0 then
      add("   no new commit in the branch %s", repo.default_branch)
   end
   if older > 0 then
      add("   older commits that %s does not have: %d", mine.full_name, older)
   end
   if #commits > 0 then
      add("   https://github.com/%s/compare/%s", mine.full_name, range)
   end
   say(table.concat(lines, "\n"))
end

-- Reports all direct and indirect forks of a repository.
local function reportForks(parent)
   local forks, message = github.getAll("/repos/" .. parent .. "/forks")
   if not forks then
      say(("\nforks of %s cannot be read: %s"):format(parent, message))
      return
   end
   for _, fork in ipairs(forks) do
      report(fork, parent)
      if fork.forks_count > 0 then reportForks(fork.full_name) end
   end
end

local origin = mine.source or mine
say(("Fork network of %s, %s"):format(origin.full_name,
   since and "changes since " .. since or "all commits that "
   .. mine.full_name .. " does not have"))
if origin ~= mine then
   report(github.must(github.get("/repos/" .. origin.full_name)))
end
reportForks(origin.full_name)
say(("\n%d repositories checked, %d with changes"):format(checked, changed))
