return {
  {
    "monaqa/dial.nvim",
    optional = true,
    keys = vim.g.vscode and {} or {
      { "<C-x>", false, mode = { "n", "v" } },
      { "g<C-a>", false, mode = { "n", "x" } },
    },
  },

  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    optional = true,
    opts = function(_, opts)
      local keys = opts.move and opts.move.keys
      if not keys then
        return
      end

      if keys.goto_next_end then
        keys.goto_next_end["]C"] = nil
      end

      if keys.goto_previous_end then
        keys.goto_previous_end["[C"] = nil
      end
    end,
  },

  {
    "rcarriga/nvim-dap-ui",
    optional = true,
    keys = {
      { "<leader>de", false, mode = "x" },
    },
  },

  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>gd", false },
    },
  },
}
