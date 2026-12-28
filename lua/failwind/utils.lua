local M = {}

M.get_capture_idx = function(captures, name)
  for i, capture in ipairs(captures) do
    if capture == name then
      return i
    end
  end
  error(string.format("capture not found: %s // %s", name, vim.inspect(captures)))
end

--- Get text for a node
---@param ctx failwind.Context
---@param node TSNode
---@return string
M.get_text = function(ctx, node)
  assert(type(ctx) == "table", "ctx must be context")

  local source = ctx.source

  ---@diagnostic disable-next-line: param-type-mismatch
  local text = vim.treesitter.get_node_text(node, source)
  text = text:gsub("FAILWIND_UNICODE_OPENING_BRACE", "{")

  return text
end

M.read_file = function(filename)
  local lines = vim.fn.readfile(filename)
  return M.fix_stupid_treesitter_brace(lines)
end

local OPENING_BRACE_PLACEHOLDER = "FAILWIND_UNICODE_OPENING_BRACE"
local BYTE_SQUOTE = 39 -- "'"
local BYTE_DQUOTE = 34 -- '"'
local BYTE_LBRACE = 123 -- "{"

local function escape_line_braces(line)
  local len = #line
  local state = 0 -- 0 = outside quotes, 1 = inside single quotes, 2 = inside double quotes
  local chunk_start = 1
  local parts = nil
  local nparts = 0

  for idx = 1, len do
    local b = line:byte(idx)
    if state == 1 then
      if b == BYTE_SQUOTE then
        state = 0
      elseif b == BYTE_LBRACE then
        if not parts then
          parts = {}
        end
        if idx > chunk_start then
          nparts = nparts + 1
          parts[nparts] = line:sub(chunk_start, idx - 1)
        end
        nparts = nparts + 1
        parts[nparts] = OPENING_BRACE_PLACEHOLDER
        chunk_start = idx + 1
      end
    elseif state == 2 then
      if b == BYTE_DQUOTE then
        state = 0
      elseif b == BYTE_LBRACE then
        if not parts then
          parts = {}
        end
        if idx > chunk_start then
          nparts = nparts + 1
          parts[nparts] = line:sub(chunk_start, idx - 1)
        end
        nparts = nparts + 1
        parts[nparts] = OPENING_BRACE_PLACEHOLDER
        chunk_start = idx + 1
      end
    else
      if b == BYTE_SQUOTE then
        state = 1
      elseif b == BYTE_DQUOTE then
        state = 2
      end
    end
  end

  if not parts then
    return line
  end

  if chunk_start <= len then
    nparts = nparts + 1
    parts[nparts] = line:sub(chunk_start, len)
  end

  return table.concat(parts, "", 1, nparts)
end

--- Fix the dumb { problem in strings
---@param lines string[]|string
---@return string
M.fix_stupid_treesitter_brace = function(lines)
  if type(lines) == "string" then
    if not lines:find("{", 1, true) then
      return lines
    end
    lines = vim.split(lines, "\n")
  end

  for i = 1, #lines do
    local line = lines[i]
    if line:find("{", 1, true) then
      lines[i] = escape_line_braces(line)
    end
  end
  return table.concat(lines, "\n")
end

--- Replace a node with text inside of the context
---@param ctx failwind.Context
---@param node TSNode
---@param replacement string
M.replace_node_with_text = function(ctx, node, replacement)
  local lines = vim.split(ctx.source, "\n")

  local start_line, start_col, end_line, end_col = node:range()
  start_line = start_line + 1
  start_col = start_col + 1
  end_line = end_line + 1
  end_col = end_col + 1

  if start_line < 1 or end_line > #lines or start_line > end_line then
    return
  end

  -- Handle single-line replacement
  if start_line == end_line then
    local line = lines[start_line]
    lines[start_line] = line:sub(1, start_col - 1) .. replacement .. line:sub(end_col)
  else
    -- Replace part of the start line
    lines[start_line] = lines[start_line]:sub(1, start_col - 1) .. replacement

    -- Replace part of the end line
    lines[end_line] = lines[end_line]:sub(end_col + 1)

    -- Remove the lines in between
    for _ = start_line + 1, end_line - 1 do
      table.remove(lines, start_line + 1)
    end
  end

  ctx:update(table.concat(lines, "\n"))
end

return M
