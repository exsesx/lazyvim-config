return {
  "lewis6991/gitsigns.nvim",
  opts = function(_, opts)
    local on_attach = opts.on_attach
    opts.on_attach = function(buffer)
      on_attach(buffer)

      local gs = require("gitsigns")
      local function map(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { buffer = buffer, desc = desc })
      end

      map({ "n", "v" }, "<leader>ghs", gs.stage_hunk, "Stage Hunk")
      map({ "n", "v" }, "<leader>ghr", gs.reset_hunk, "Reset Hunk")
      map("n", "<leader>ghu", gs.stage_hunk, "Toggle Stage Hunk")
    end
  end,
}
