return {
  "stevearc/conform.nvim",
  opts = {
    -- NOTE: Biome + Prettier based on cwd

    formatters = {
      sqlfluff = {
        args = { "format", "-" },
      },
      prettier = {
        require_cwd = true,
      },
    },
    formatters_by_ft = {
      zig = { "zigfmt" },
    },
  },
}
