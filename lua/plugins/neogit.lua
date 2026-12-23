return {
  "NeogitOrg/neogit",
  cmd = "Neogit",
  keys = {
    { "<leader>gn", "<Cmd>Neogit kind=tab<CR>", desc = "Open Neogit" },
  },
  dependencies = {
    "nvim-lua/plenary.nvim",
    "esmuellert/codediff.nvim",
  },
  opts = {
    disable_context_highlighting = true,
    process_spinner = true,
    graph_style = "kitty",
    kind = "auto",
    diff_viewer = "codediff",
    integrations = {
      codediff = true,
      snacks = true,
    },
  },
}
