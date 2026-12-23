local inside_rex = (vim.env.REX_BLOCK or "") ~= ""

return {
  "baggiponte/rex-navigator.nvim",
  cond = inside_rex,
  opts = { mappings = false },
  keys = {
    { "<C-h>", "<Plug>(RexNavigateLeft)", remap = true, desc = "Go to Left Window or Pane" },
    { "<C-j>", "<Plug>(RexNavigateDown)", remap = true, desc = "Go to Lower Window or Pane" },
    { "<C-k>", "<Plug>(RexNavigateUp)", remap = true, desc = "Go to Upper Window or Pane" },
    { "<C-l>", "<Plug>(RexNavigateRight)", remap = true, desc = "Go to Right Window or Pane" },
  },
}
