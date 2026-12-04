return {
  "lewis6991/gitsigns.nvim",
  opts = function(_, opts)
    local on_attach = opts.on_attach
    opts.on_attach = function(buffer)
      on_attach(buffer)

      local gs = require("gitsigns")
      -- Keep LazyVim's range-aware stage/reset mappings and add the normal-mode toggle.
      vim.keymap.set("n", "<leader>ghu", gs.stage_hunk, {
        buffer = buffer,
        desc = "Toggle Stage Hunk",
      })
    end
  end,
}
