---@module "flash"

return {
  "folke/flash.nvim",
  enabled = not vim.g.vscode,
  event = false,
  keys = {
    {
      "S",
      false,
      mode = { "n", "x", "o" },
    },
  },
  ---@type Flash.Config
  opts = {
    modes = {
      char = {
        enabled = false,
        autohide = not vim.g.vscode,
      },
    },
  },
}
