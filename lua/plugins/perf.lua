return {
  {
    "windwp/nvim-ts-autotag",
    optional = true,
    event = false,
    ft = {
      "html",
      "xml",
      "javascript",
      "javascriptreact",
      "typescript",
      "typescriptreact",
      "svelte",
      "vue",
      "markdown.mdx",
    },
    opts = {
      opts = {
        enable_rename = false,
      },
    },
  },
  {
    "ThePrimeagen/refactoring.nvim",
    optional = true,
    event = false,
  },
  {
    "nvim-mini/mini.pairs",
    optional = true,
    event = function()
      return { "InsertEnter", "CmdlineEnter" }
    end,
  },
  {
    "folke/ts-comments.nvim",
    optional = true,
    event = function()
      return { "LazyFile" }
    end,
  },
}
