return {
  { "mason-org/mason.nvim", opts = { ui = { border = "rounded" } } },
  -- Keep Mason from auto-enabling Copilot when its server is installed.
  {
    "neovim/nvim-lspconfig",
    opts = { servers = { copilot = { enabled = false } } },
  },
}
