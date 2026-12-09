return {
  "folke/which-key.nvim",
  opts = {
    spec = {
      {
        mode = { "n", "v" },
        { "<leader>l", group = "lsp/lazy" },
        { "<leader>m", group = "multicursor" },
        { "<leader>gd", group = "diffview" },
        { "<leader>r", group = "refactor", icon = " " },
      },
    },
  },
}
