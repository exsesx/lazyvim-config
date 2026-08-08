-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

vim.g.loaded_netrwPlugin = 1
vim.g.loaded_netrw = 1

vim.opt.scrolloff = 10

-- hide invisible characters (tabs, etc.)
vim.opt.list = false

vim.opt.listchars = {
  tab = "▷ ", -- Tab character (two characters: ▷ and space)
  trail = "·", -- Trailing space
  extends = "◣", -- Characters extending past the end of the line
  precedes = "◢", -- Characters preceding the start of the line
  nbsp = "○", -- Non-breaking space
}

-- 0.12 built-in LSP features
vim.lsp.document_color.enable(true, { style = "virtual" })
vim.lsp.linked_editing_range.enable()

-- disable popup/float transparency
vim.opt.pumblend = 0
vim.o.winblend = 0

-- add border to diagnostic window
vim.diagnostic.config({
  float = { border = "rounded" },
})

-- completions
vim.opt.completeopt = { "menu", "menuone", "noselect", "nearest" }
vim.opt.shortmess:append("c")

-- enable wrap by default
vim.opt.wrap = true

vim.opt.cursorline = false

vim.g.autoformat = false

vim.g.snacks_animate = false

vim.opt.diffopt:append("inline:word")

vim.opt.swapfile = false
vim.opt.spell = false

vim.opt.laststatus = 3

-- in cmp, instead of inline suggestions
vim.g.ai_cmp = false

-- PERF: reduce the number of redraws
vim.opt.relativenumber = false

-- Zig
vim.g.zig_fmt_autosave = 0
