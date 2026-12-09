return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        taplo = {
          root_dir = function(bufnr, on_dir)
            on_dir(
              vim.fs.root(bufnr, { ".taplo.toml", "taplo.toml", ".jj", ".git" })
                or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
            )
          end,
        },
      },
    },
  },
}
