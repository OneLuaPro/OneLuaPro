-- issue-download.lua
--
-- Saves all open issues of a GitHub repository, with their comments, in one
-- text file.
--
--   lua issue-download.lua <owner>/<name>
--
-- The result is the file <name>-issues.md in the current directory. Open pull
-- requests are included and marked as such, because GitHub treats them as
-- issues.
--
-- The GitHub token is read from the environment variable GITHUB_TOKEN. The
-- script only reads. docs/tools.md describes how to use it.

local argparse = require "argparse"

local here = arg[0]:match "^(.*)[/\\]" or "."
package.path = here .. "/?.lua;" .. package.path
local github = require "github" "issue-download"

local parser = argparse("issue-download.lua",
   "Saves all open issues of a GitHub repository in one text file.")
parser:argument("repository", "Repository in the form owner/name.")
   :convert(github.repository)
local repository = parser:parse().repository

local function getAll(path)
   return github.must(github.getAll(path))
end

-- Missing values are cjson.null, for example the user of a deleted account.
local function login(user)
   return type(user) == "table" and user.login or "(deleted account)"
end

local function text(body)
   if type(body) ~= "string" or body == "" then return "(no text)" end
   return (body:gsub("\r\n", "\n"))
end

local issues = getAll("/repos/" .. repository
                      .. "/issues?state=open&sort=created&direction=asc")
local out, pulls, total = {}, 0, 0

local function add(format, ...)
   out[#out + 1] = format:format(...)
end

for index, issue in ipairs(issues) do
   io.write(("\r%d of %d"):format(index, #issues))
   io.flush()
   local isPull = issue.pull_request ~= nil
   if isPull then pulls = pulls + 1 end

   local labels = {}
   for _, label in ipairs(issue.labels) do labels[#labels + 1] = label.name end

   add("\n===== %s #%d: %s =====", isPull and "PULL REQUEST" or "ISSUE",
       issue.number, issue.title)
   add("%s", issue.html_url)
   add("by %s (%s), %s, labels: %s, comments: %d\n", login(issue.user),
       issue.author_association, issue.created_at:sub(1, 10),
       #labels > 0 and table.concat(labels, ", ") or "none", issue.comments)
   add("%s", text(issue.body))

   if issue.comments > 0 then
      local comments = getAll(("/repos/%s/issues/%d/comments")
                              :format(repository, issue.number))
      for _, comment in ipairs(comments) do
         total = total + 1
         add("\n--- comment by %s (%s), %s ---\n", login(comment.user),
             comment.author_association, comment.created_at:sub(1, 10))
         add("%s", text(comment.body))
      end
   end
end
io.write "\n"

local summary = ("%d open issues, %d open pull requests, %d comments")
                :format(#issues - pulls, pulls, total)
local fileName = repository:match "[^/]+$" .. "-issues.md"
local file, err = io.open(fileName, "wb")
if not file then github.quit(err) end
assert(file:write("Open issues of ", repository, ", ",
                  os.date "!%Y-%m-%d %H:%M UTC", "\n", summary, "\n",
                  table.concat(out, "\n"), "\n"))
assert(file:close())
print(summary)
print("saved in " .. fileName)
