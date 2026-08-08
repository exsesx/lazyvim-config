return {
  "folke/which-key.nvim",
  opts = {
    spec = {
      {
        mode = { "n", "v" },
        { "<leader>l", group = "lsp/lazy" },
        { "<leader>gd", group = "diffview" },
        { "<leader>r", group = "refactor", icon = " " },
      },
    },
  },
}
