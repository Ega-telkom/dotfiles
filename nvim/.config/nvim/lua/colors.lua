local colors = {
  bg = "#000000",
  mantle = "#000000",
  crust = "#000000",
  surface0 = "#040505",
  surface1 = "#0c0f0d",
  surface2 = "#161a18",
  fg = "#dcdfdd",
  primary = "#79c5a9",
  secondary = "#7dc1c3",
  accent = "#dd9dbc",
  cursor = "#79c5a9",
  black = "#242525",
  red = "#f9455a",
  green = "#1fa875",
  yellow = "#caa003",
  blue = "#01abf6",
  magenta = "#ea4aa2",
  cyan = "#00adc0",
  white = "#dcdfdd",
  bright_black = "#6a6e6e",
  bright_red = "#ffb8bc",
  bright_green = "#5fecaf",
  bright_yellow = "#ffd437",
  bright_blue = "#92d8ff",
  bright_magenta = "#ffb4d9",
  bright_cyan = "#35eaff",
  bright_white = "#f8f8f8",
}

vim.o.termguicolors = true
vim.g.colors_name = "colorterm"
vim.o.background = "dark"

vim.cmd("hi clear")
if vim.fn.exists("syntax_on") then
    vim.cmd("syntax reset")
end

local hl = function(group, opts)
  vim.api.nvim_set_hl(0, group, opts)
end

-- UI
hl("Normal", { fg = colors.fg, bg = colors.bg })
hl("NormalFloat", { fg = colors.fg, bg = colors.surface2 })
hl("FloatBorder", { fg = colors.fg, bg = colors.surface2 })
hl("Cursor", { fg = colors.bg, bg = colors.cursor })
hl("CursorLine", { bg = colors.surface1 })
hl("LineNr", { fg = colors.bright_black })
hl("CursorLineNr", { fg = colors.bright_yellow, bold = true})
hl("ColorColumn", { bg = colors.surface2 })
hl("Comment", { fg = colors.bright_black})
hl("Search", { fg = colors.bg, bg = colors.yellow })
hl("Visual", { bg = colors.black })
hl("Pmenu", { fg = colors.fg, bg = colors.surface2 })
hl("PmenuSel", { fg = colors.surface2, bg = colors.primary })
hl("VertSplit", { fg = colors.crust, bg = colors.crust })
hl("StatusLine", { fg = colors.fg, bg = colors.surface2 })
hl("StatusLineNC", { fg = colors.surface1, bg = colors.mantle })
hl("SignColumn", { bg = colors.bg })
hl("Folded", { fg = colors.blue, bg = colors.surface0 })
hl("Directory", { fg = colors.bright_yellow })
hl("EndOfBuffer", { fg = colors.bg })
hl("HighlightPatterns", { fg = colors.bg, bg = colors.bright_yelow })

-- Basic syntax highlighting
hl("Keyword", { fg = colors.bright_yellow })
hl("Special", { fg = colors.bright_yellow })
hl("String", { fg = colors.bright_black })
hl("Statement", { fg = colors.bright_yellow })
hl("Constant", { fg = colors.blue })

-- Everything else
hl("Type", { fg = colors.fg })
hl("Function", { fg = colors.fg })
hl("Operator", { fg = colors.fg })
hl("Identifier", { fg = colors.fg })
hl("Number", { fg = colors.fg })
hl("PreProc", { fg = colors.fg })
hl("Special", { fg = colors.fg })

-- Treesitter
hl("@string", { fg = colors.bright_black })
hl("@variable", { fg = colors.fg })
hl("@variable.builtin", { fg = colors.fg })
hl("@property", { fg = colors.fg })
hl("@parameter", { fg = colors.fg })
hl("@tag", { fg = colors.fg })
hl("@tag.attribute", { fg = colors.fg })
hl("@markup.heading", { fg = colors.fg })
hl("@markup.link", { fg = colors.fg })

-- LSP Diagnostics
hl("DiagnosticError", { fg = colors.red })
hl("DiagnosticWarn", { fg = colors.yellow })
hl("DiagnosticInfo", { fg = colors.blue })
hl("DiagnosticHint", { fg = colors.cyan })
hl("LspSignatureActiveParameter", { fg = colors.accent, bold = true })
