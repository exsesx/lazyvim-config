-- Performance-focused lazy-loading overrides for LazyVim extras.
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
      "markdown",
    },
  },
  {
    "ThePrimeagen/refactoring.nvim",
    optional = true,
    -- Already lazy-loaded via LazyVim's <leader>r* keys.
    event = false,
  },
}
