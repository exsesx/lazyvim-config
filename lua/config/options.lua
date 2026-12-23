vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_node_provider = 0
vim.g.loaded_nvim_dir_plugin = 1

if vim.env.TERM_PROGRAM == "rex" and not vim.env.SNACKS_KITTY then
  vim.env.SNACKS_KITTY = "1"
end

vim.opt.scrolloff = 10
vim.opt.scrolloffpad = 1

vim.g.root_spec = { "lsp", { ".jj", ".git", "lua" }, "cwd" }

vim.opt.fillchars = {
  diff = "╱",
  eob = " ",
  vert = " ",
  lastline = "·",
}

vim.opt.list = false

vim.opt.listchars = {
  tab = "▷ ",
  trail = "·",
  extends = "◣",
  precedes = "◢",
  nbsp = "○",
}

vim.opt.pumblend = 0
vim.o.winborder = "rounded"
vim.o.pumborder = "rounded"

vim.opt.completeopt = { "menu", "menuone", "noselect", "nearest" }

vim.opt.wrap = true

vim.opt.cursorline = false
vim.opt.guicursor = {
  "n-v-c-sm:block",
  "i-ci-ve:ver25",
  "r-cr-o:hor20",
  "t:block-TermCursor",
  "a:blinkon0",
}

vim.g.autoformat = false

vim.g.snacks_animate = false

vim.opt.diffopt:append("inline:word")
vim.opt.jumpoptions = "stack,view"
vim.o.inccommand = "split"

vim.opt.swapfile = false

vim.opt.cmdheight = 0
vim.opt.showcmd = false
vim.opt.shortmess:append("u")
vim.opt.messagesopt:append({ "timeout:4000", "pager:<CR>", "progress:" })

require("config.statusline").setup()

local ok, err = pcall(function()
  require("vim._core.ui2").enable({
    msg = {
      targets = "msg",
    },
  })
  require("config.messages").setup()
end)
if not ok then
  vim.schedule(function()
    vim.notify("ui2 unavailable: " .. tostring(err), vim.log.levels.WARN)
  end)
end

vim.opt.relativenumber = false
vim.opt.statuscolumn = "%s%=%l "
vim.opt.synmaxcol = 300

vim.g.lazyvim_python_lsp = "basedpyright"

vim.g.zig_fmt_autosave = 0
