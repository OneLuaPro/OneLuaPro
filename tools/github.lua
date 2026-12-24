-- github.lua
--
-- Read access to the GitHub API, the common part of the scripts in this
-- folder.
--
--   local github = require("github")("<name of the script>" [, anonymous])
--
-- The token is read from the environment variable GITHUB_TOKEN. It needs no
-- permissions for public repositories and is sent to api.github.com only.
-- With anonymous = true no token is necessary and none is sent, but GitHub
-- allows only 60 requests per hour.

local API = "https://api.github.com"
local PAGE_SIZE = 100
local TIMEOUT = 30              -- s

local curl = require "cURL"
local json = require "cjson"

return function(script, anonymous)
   local github = { PAGE_SIZE = PAGE_SIZE }

   -- Ends the script with an error message.
   function github.quit(message)
      io.stderr:write(script, ": ", message, "\n")
      os.exit(1)
   end
   local quit = github.quit

   local token = not anonymous and os.getenv "GITHUB_TOKEN"

   -- Returns the decoded answer, or nil and a message if GitHub refuses this
   -- request only. cURL checks certificate and host name; NATIVE_CA makes it
   -- use the certificates of Windows.
   function github.get(path)
      local headers = { "Accept: application/vnd.github+json" }
      if not anonymous then
         if not token or token == "" then
            quit "the environment variable GITHUB_TOKEN is not set"
         end
         headers[2] = "Authorization: Bearer " .. token
      end
      local parts = {}
      local request = curl.easy {
         url = API .. path,
         timeout = TIMEOUT,
         followlocation = true,
         useragent = script,
         httpheader = headers,
         writefunction = function(part)
            parts[#parts + 1] = part
            return #part
         end,
      }
      request:setopt_ssl_options(curl.SSLOPT_NATIVE_CA)
      local ok, err = pcall(request.perform, request)
      local status = ok and request:getinfo_response_code()
      request:close()
      if not ok then quit(tostring(err)) end

      local decoded, answer = pcall(json.decode, table.concat(parts))
      if status == 200 and decoded then return answer end
      local message = "HTTP status " .. status
      if decoded and type(answer) == "table" and answer.message then
         message = message .. ", " .. answer.message
      end
      message = message .. " (" .. path .. ")"
      -- wrong token or too many requests: every other request would fail, too
      if status == 401 or status == 403 or status == 429 then quit(message) end
      return nil, message
   end

   -- Returns one page of a list. The first page has the number 1.
   function github.getPage(path, page)
      local separator = path:find("?", 1, true) and "&" or "?"
      return github.get(("%s%sper_page=%d&page=%d")
                        :format(path, separator, PAGE_SIZE, page))
   end

   -- Returns the entries of all pages of a list, or nil and a message.
   function github.getAll(path)
      local all, page = {}, 1
      repeat
         local entries, message = github.getPage(path, page)
         if not entries then return nil, message end
         table.move(entries, 1, #entries, #all + 1, all)
         page = page + 1
      until #entries < PAGE_SIZE
      return all
   end

   -- Returns its first argument, or ends the script if there is no answer.
   function github.must(answer, message)
      if not answer then quit(message) end
      return answer
   end

   -- For argparse: accepts a repository in the form owner/name.
   function github.repository(text)
      if text:match "^[%w%-_]+/[%w%-_.]+$" then return text end
      return nil, "the repository must have the form owner/name: " .. text
   end

   return github
end
