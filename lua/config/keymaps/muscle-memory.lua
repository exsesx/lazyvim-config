local map = vim.keymap.set
local del = vim.keymap.del

pcall(del, "n", "<leader>l")
map("n", "<leader>ll", "<Cmd>Lazy<CR>", { desc = "Lazy" })
map("n", "<leader>le", "<Cmd>LazyExtras<CR>", { desc = "Lazy Extras" })

map("n", "J", function()
  local pos = vim.api.nvim_win_get_cursor(0)
  local prefix = vim.v.count > 0 and tostring(vim.v.count) or ""
  vim.cmd.normal({ args = { prefix .. "J" }, bang = true })
  local row = math.min(pos[1], vim.api.nvim_buf_line_count(0))
  local line = vim.api.nvim_buf_get_lines(0, row - 1, row, false)[1] or ""
  local col = math.min(pos[2], math.max(#line - 1, 0))
  vim.api.nvim_win_set_cursor(0, { row, col })
end, { desc = "Join lines and keep cursor position", silent = true })
map(
  "n",
  "n",
  "'Nn'[v:searchforward].'zzzv'",
  { expr = true, desc = "Next search result and center" }
)
map(
  "n",
  "N",
  "'nN'[v:searchforward].'zzzv'",
  { expr = true, desc = "Previous search result and center" }
)

map("n", "yc", "yygccp", { desc = "Duplicate a line and comment out the first line", remap = true })

map({ "n", "x" }, "gl", "$", { remap = true, desc = "Go to last character of the line" })
map({ "n", "x" }, "gh", "^", { remap = true, desc = "Go to first character of the line" })

map("n", "]p", "]p`[=`]", { desc = "Paste after and format" })
map("n", "[p", "[p`[=`]", { desc = "Paste before and format" })

map("x", "]p", "p`[=`]`[", { desc = "Replace selection and format" })
map("x", "[p", "P`[=`]`[", { desc = "Replace selection and format" })

map("x", "<leader>p", "P`[=`]`[", { desc = "Replace selection and format" })

map("x", "<leader>d", '"_d', { desc = "Delete selection" })

map("x", "<leader>c", '"_c', { desc = "Change selection" })
