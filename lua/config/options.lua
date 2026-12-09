-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Disable unused legacy remote plugin providers.
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_node_provider = 0

vim.opt.scrolloff = 10
vim.opt.scrolloffpad = 1

-- Auto-reload files changed on disk via 0.13 native OS filesystem watchers.
vim.opt.autoread = true

-- Recognize Jujutsu (.jj) workspaces alongside Git for LazyVim/Snacks root detection.
vim.g.root_spec = { "lsp", { ".jj", ".git", "lua" }, "cwd" }

-- hide invisible characters (tabs, etc.)
vim.opt.list = false

vim.opt.listchars = {
  tab = "▷ ", -- Tab character (two characters: ▷ and space)
  trail = "·", -- Trailing space
  extends = "◣", -- Characters extending past the end of the line
  precedes = "◢", -- Characters preceding the start of the line
  nbsp = "○", -- Non-breaking space
}

-- disable popup/float transparency and standardize float borders
vim.opt.pumblend = 0
vim.o.winblend = 0
vim.o.winborder = "rounded"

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
vim.opt.guicursor = {
  "n-v-c-sm:block",
  "i-ci-ve:ver25",
  "r-cr-o:hor20",
  "t:block-TermCursor",
  "a:blinkwait700-blinkoff400-blinkon250",
}

vim.g.autoformat = false

vim.g.snacks_animate = false

vim.opt.diffopt:append("inline:word")
vim.opt.jumpoptions = "stack,view"
vim.o.inccommand = "split"

vim.opt.swapfile = false
vim.opt.spell = false

vim.opt.laststatus = 3
vim.opt.cmdheight = 0

-- in cmp, instead of inline suggestions
vim.g.ai_cmp = false

-- PERF: reduce the number of redraws and cap legacy regex syntax on minified lines
vim.opt.relativenumber = false
vim.opt.synmaxcol = 300

-- Zig
vim.g.zig_fmt_autosave = 0
