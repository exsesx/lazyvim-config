return {
  {
    "stevearc/oil.nvim",
    lazy = true,
    cmd = "Oil",
    keys = {
      { "<leader>fo", "<Cmd>Oil<CR>", desc = "Oil" },
      { "-", "<Cmd>Oil<CR>", desc = "Open Parent Directory" },
    },
    opts = {
      default_file_explorer = false,
      watch_for_changes = true,
      delete_to_trash = true,
    },
    dependencies = { { "nvim-mini/mini.icons", opts = {} } },
  },
}
