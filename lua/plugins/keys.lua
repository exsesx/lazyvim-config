-- Disable LazyVim keys at their source so loading the plugin cannot reinstall them.
return {
  -- <C-x> dispatches between multicursor skip and dial decrement: ../config/keymaps/multicursor.lua
  {
    "monaqa/dial.nvim",
    optional = true,
    keys = {
      { "<C-x>", false, mode = { "n", "v" } },
    },
  },

  -- Visual <leader>d is "Delete selection" (../config/keymaps/muscle-memory.lua); keep normal-mode Eval.
  {
    "rcarriga/nvim-dap-ui",
    optional = true,
    keys = {
      { "<leader>de", false, mode = "x" },
    },
  },

  -- <leader>gd is the diffview group (<leader>gdd/gdf/gdo); the hunks picker stays on <leader>fd.
  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>gd", false },
    },
  },
}
