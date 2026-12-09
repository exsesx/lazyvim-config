-- LazyVim loads this after its default keymaps on VeryLazy.
require("config.keymaps.muscle-memory")

if vim.g.vscode then
  require("config.keymaps.vscode")
else
  require("config.keymaps.copy-utils")
  require("config.keymaps.git")
  require("config.keymaps.multicursor")
  require("config.keymaps.other")
  require("config.keymaps.treesitter")
  require("config.keymaps.undotree")
end
