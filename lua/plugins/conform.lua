return {
  "stevearc/conform.nvim",
  opts = {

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
