return {
  "NeogitOrg/neogit",
  cmd = "Neogit",
  keys = {
    { "<leader>gn", "<Cmd>Neogit kind=tab<CR>", desc = "Open Neogit" },
  },
  dependencies = {
    "nvim-lua/plenary.nvim",
    "sindrets/diffview.nvim",
  },
  opts = {
    disable_context_highlighting = true,
    process_spinner = true,
    graph_style = "kitty",
    kind = "auto",
    integrations = {
      diffview = true,
      snacks = true,
    },
  },
}
