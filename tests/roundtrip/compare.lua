-- compare.lua
--
-- Compares and damages values. Uses only the standard library, so that the
-- judge of the round trip does not depend on the modules under test.

local compare = {}

-- Like assert, but without the position in the source file in the message.
function compare.check(condition, message, ...)
   if not condition then error(message or "unknown error", 0) end
   return condition, message, ...
end

local function show(value)
   if value == nil then return "missing" end
   if type(value) == "table" then return "a table" end
   if type(value) ~= "string" then return tostring(value) end
   if #value > 40 then value = value:sub(1, 40) .. "..." end
   return (("%q"):format(value):gsub("\\\n", "\\n"))
end

local function equalNumbers(got, known, options)
   if options.digits then
      local format = "%." .. options.digits .. "g"
      return format:format(got) == format:format(known)
   elseif options.tolerance then
      return math.abs(got - known) <= options.tolerance
   end
   return got == known and math.type(got) == math.type(known)
end

-- Returns nil if both values are equal, otherwise a text with the first
-- difference. Numbers must have the same subtype, integer or float, unless
-- an option allows less:
--   digits      only so many digits have to be equal
--   tolerance   allowed difference
function compare.difference(got, known, options, name)
   options, name = options or {}, name or "value"
   local equal
   if type(got) ~= type(known) then
      equal = false
   elseif type(known) == "table" then
      for key, item in pairs(known) do
         local text = compare.difference(got[key], item, options,
                                         name .. "." .. tostring(key))
         if text then return text end
      end
      for key in pairs(got) do
         if known[key] == nil then
            return name .. "." .. tostring(key) .. " is not expected"
         end
      end
      return nil
   elseif type(known) == "number" then
      equal = equalNumbers(got, known, options)
   else
      equal = got == known
   end
   if equal then return nil end
   return ("%s is %s instead of %s"):format(name, show(got), show(known))
end

-- Raises an error if the values are different.
function compare.same(step, got, known, options)
   local text = compare.difference(got, known, options)
   if text then error(step .. ": " .. text, 0) end
end

-- Returns a copy with one small damage: one changed bit in the middle of a
-- text, or one changed value in the middle of a table. With target the bit
-- is in the last character of this part of the text, wherever it occurs:
-- database files may contain old copies that nobody reads.
function compare.damaged(value, target)
   if type(value) == "string" then
      if value == "" then return "?" end
      local function flip(position)
         return string.char(value:byte(position) ~ 1)
      end
      if not target then
         local middle = #value // 2 + 1
         return value:sub(1, middle - 1) .. flip(middle)
            .. value:sub(middle + 1)
      end
      local parts, start = {}, 1
      local first, last = value:find(target, 1, true)
      compare.check(first, "the text to damage was not found")
      while first do
         parts[#parts + 1] = value:sub(start, last - 1) .. flip(last)
         start = last + 1
         first, last = value:find(target, start, true)
      end
      return table.concat(parts) .. value:sub(start)
   elseif type(value) == "number" then
      return value + 1
   elseif type(value) == "boolean" then
      return not value
   end

   local leaves = {}
   local function clone(source, path)
      local result = {}
      for key, item in pairs(source) do
         local itemPath = path .. "." .. tostring(key)
         if type(item) == "table" then
            result[key] = clone(item, itemPath)
         else
            result[key] = item
            leaves[#leaves + 1] = { path = itemPath, at = result, key = key }
         end
      end
      return result
   end
   local result = clone(value, "")
   table.sort(leaves, function(a, b) return a.path < b.path end)
   local leaf = leaves[#leaves // 2 + 1]
   leaf.at[leaf.key] = compare.damaged(leaf.at[leaf.key])
   return result
end

return compare
