return {
  {
    "nvim-treesitter/nvim-treesitter",
    init = function()
      vim.filetype.add({ extension = { blood = "blood" } })

      vim.api.nvim_create_autocmd("FileType", {
        pattern = "blood",
        callback = function(event)
          vim.bo[event.buf].commentstring = "// %s"
        end,
      })

      vim.api.nvim_create_autocmd("User", {
        pattern = "TSUpdate",
        callback = function()
          require("nvim-treesitter.parsers").blood = {
            install_info = {
              url = "https://github.com/anomalyco/tree-sitter-blood",
              queries = "queries",
            },
          }
        end,
      })
    end,
    opts = { ensure_installed = { "blood" } },
  },

  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        blood = {
          mason = false,
          cmd = { "blood", "lsp" },
          filetypes = { "blood" },
          root_markers = { "workspace.blood", "package.blood" },
        },
      },
    },
  },
}
