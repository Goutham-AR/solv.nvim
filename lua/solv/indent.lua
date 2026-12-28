local M = {}

local OPENERS = { ["("] = true, ["{"] = true, ["["] = true }
local CLOSERS = { [")"] = true, ["}"] = true, ["]"] = true }

--- Whether a statement goes on after this code.
local function continues(code)
  return code:match("[-+*/=<>:]$") ~= nil or code:match("%f[%w_]and$") ~= nil or code:match("%f[%w_]or$") ~= nil
end

--- Reads the lines above `lnum`, skipping strings and comments. Returns the
--- brackets still open, as { row, before = the line of code above that row },
--- the last line of code, and whether `lnum` starts inside a string.
local function scan(lines, lnum)
  local open, last, in_string = {}, "", false
  for row = 1, lnum - 1 do
    local line, col, code = lines[row], 1, ""
    while col <= #line do
      local char = line:sub(col, col)
      if in_string then
        if char == "\\" then
          col = col + 1 -- an escape, such as \"
        elseif char == '"' then
          in_string = false
        end
      elseif char == '"' then
        in_string = true
      elseif line:sub(col, col + 1) == "//" then
        break
      elseif OPENERS[char] then
        open[#open + 1] = { row = row, before = last }
      elseif CLOSERS[char] then
        open[#open] = nil
      end
      code = code .. char
      col = col + 1
    end
    if code:match("%S") then last = vim.trim(code) end
  end
  return open, last, in_string
end

--- The indent of line `lnum`, or -1 to leave it as it is.
function M.get(lines, lnum, width)
  local open, last, in_string = scan(lines, lnum)
  if in_string then return -1 end

  local line = vim.trim(lines[lnum])
  local base = 0
  if #open > 0 then
    local bracket = open[#open]
    local opener = lines[bracket.row]
    base = vim.fn.strdisplaywidth(opener:match("^%s*"))
    -- A `needs` or the rest of a condition is indented on its own line, but the
    -- body it opens belongs to the line that the statement started on.
    if opener:match("^%s*needs%f[^%w_]") or bracket.before:match("%f[%w_]and$") or bracket.before:match("%f[%w_]or$") then
      base = math.max(0, base - width)
    end
    if CLOSERS[line:sub(1, 1)] then return base end
    base = base + width
  end
  if line:match("^needs%f[^%w_]") or line:match("^%.[%a_]") or continues(last) then return base + width end
  return base
end

function M.expr()
  return M.get(vim.api.nvim_buf_get_lines(0, 0, vim.v.lnum, false), vim.v.lnum, vim.fn.shiftwidth())
end

return M
