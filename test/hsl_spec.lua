local context = require "failwind.context"
local failwind_hl = require "failwind.highlight"

---@diagnostic disable-next-line: undefined-field
local eq = assert.are.same

describe("failwind hsl", function()
  it("evaluates chromatic hsl(...) to hex string", function()
    local text = [[
highlight {
  keyword {
    color: hsl(0, 100%, 50%);
  }
} ]]
    local ctx = context.new(text)
    local highlights = failwind_hl.evaluate_highlight_blocks(ctx, ctx.root)
    eq({
      ["@keyword"] = { fg = "#FF0000" },
    }, highlights)
  end)

  it("evaluates zero-saturation hsl(...) grayscale colors to hex strings", function()
    local text = [[
highlight {
  black {
    color: hsl(0, 0%, 0%);
  }
  gray {
    color: hsl(180, 0%, 50%);
  }
  white {
    color: hsl(240, 0%, 100%);
  }
  alpha_gray {
    color: hsla(90, 0%, 50%, 0.5);
  }
} ]]
    local ctx = context.new(text)
    local highlights = failwind_hl.evaluate_highlight_blocks(ctx, ctx.root)
    eq({
      ["@black"] = { fg = "#000000" },
      ["@gray"] = { fg = "#808080" },
      ["@white"] = { fg = "#FFFFFF" },
      ["@alpha_gray"] = { fg = "#808080" },
    }, highlights)
  end)
end)
