return {
  "folke/which-key.nvim",
  opts = {
    defer = function(ctx)
      return ctx.mode == "v" or ctx.mode == "V" or ctx.mode == "<C-V>"
    end,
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
