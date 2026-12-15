---@module "flash"

return {
  "folke/flash.nvim",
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
      },
    },
  },
}
