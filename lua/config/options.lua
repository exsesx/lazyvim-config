vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_node_provider = 0
vim.g.loaded_nvim_dir_plugin = 1

vim.opt.scrolloff = 10
vim.opt.scrolloffpad = 1

vim.g.root_spec = { "lsp", { ".jj", ".git", "lua" }, "cwd" }

vim.opt.fillchars = {
  foldopen = "",
  foldclose = "",
  fold = " ",
  foldsep = " ",
  diff = "╱",
  eob = " ",
  vert = " ",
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
vim.o.showcmdloc = "statusline"
vim.opt.shortmess:append("u")
vim.opt.messagesopt:append({ "timeout:4000", "pager:<CR>", "progress:" })

if not vim.g.vscode then
  require("config.statusline").setup()

  local ok, ui2 = pcall(require, "vim._core.ui2")
  if ok then
    ui2.enable({
      enable = true,
      msg = {
        targets = "msg",
      },
    })
  end
end

vim.g.ai_cmp = false

vim.opt.relativenumber = false
vim.opt.statuscolumn = "%s%=%l "
vim.opt.synmaxcol = 300

vim.g.lazyvim_python_lsp = "basedpyright"

vim.g.zig_fmt_autosave = 0
