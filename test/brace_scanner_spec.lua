local util = require "failwind.utils"

---@diagnostic disable-next-line: undefined-field
local eq = assert.are.same

local PLACEHOLDER = "FAILWIND_UNICODE_OPENING_BRACE"

describe("failwind.utils.fix_stupid_treesitter_brace", function()
  it("leaves lines without opening braces unchanged for both string and table input", function()
    local text = "color: #ff0000;\nfont-weight: bold;"
    eq(text, util.fix_stupid_treesitter_brace(text))
    eq(text, util.fix_stupid_treesitter_brace { "color: #ff0000;", "font-weight: bold;" })
  end)

  it("leaves opening braces outside quotes unchanged", function()
    local text = "options {\n  :repo('oil') {}\n}"
    eq(text, util.fix_stupid_treesitter_brace(text))
  end)

  it("replaces opening braces inside single-quoted strings", function()
    local input = "lua_ls: lua('require(\"lspconfig\").lua_ls.setup {}');"
    local expected = "lua_ls: lua('require(\"lspconfig\").lua_ls.setup " .. PLACEHOLDER .. "}');"
    eq(expected, util.fix_stupid_treesitter_brace(input))
  end)

  it("replaces opening braces inside double-quoted strings", function()
    local input = '@winbar "%{v:lua.CustomOilBar()}";'
    local expected = '@winbar "%' .. PLACEHOLDER .. 'v:lua.CustomOilBar()}";'
    eq(expected, util.fix_stupid_treesitter_brace(input))
  end)

  it("tracks nested quotes independently and stops replacing after closing quote", function()
    local input = '"a\'{b}\'c" \'d"{e}"f\' {g}'
    local expected = '"a\'' .. PLACEHOLDER .. 'b}\'c" \'d"' .. PLACEHOLDER .. 'e}"f\' {g}'
    eq(expected, util.fix_stupid_treesitter_brace(input))
  end)

  it("replaces consecutive opening braces inside quotes and handles unclosed quotes", function()
    local input = "'{{{' \"{{{\" {{{\nx: 'open { brace\ny: \"open { brace"
    local p3 = PLACEHOLDER .. PLACEHOLDER .. PLACEHOLDER
    local expected = "'" .. p3 .. "' \"" .. p3 .. '" {{{\nx: \'open ' .. PLACEHOLDER .. ' brace\ny: "open ' .. PLACEHOLDER .. " brace"
    eq(expected, util.fix_stupid_treesitter_brace(input))
  end)

  it("handles empty inputs and examples/kickstart.css", function()
    eq("", util.fix_stupid_treesitter_brace "")
    eq("", util.fix_stupid_treesitter_brace {})
    local result = util.read_file "examples/kickstart.css"
    assert.is_truthy(result:find("lua_ls.setup " .. PLACEHOLDER .. "}", 1, true))
    assert.is_truthy(result:find("options {", 1, true))
  end)
end)
