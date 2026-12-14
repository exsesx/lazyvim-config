-- Disable LazyVim keys at their source so loading the plugin cannot reinstall them.
return {
  -- Terminal multicursor mappings dispatch to Dial when no extra cursors are active.
  {
    "monaqa/dial.nvim",
    optional = true,
    keys = vim.g.vscode and {} or {
      { "<C-x>", false, mode = { "n", "v" } },
      { "g<C-a>", false, mode = "n" },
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
