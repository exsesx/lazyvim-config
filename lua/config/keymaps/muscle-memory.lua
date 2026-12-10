-- Shared LazyVim shortcuts for terminal Neovim and VS Code.

local map = vim.keymap.set
local del = vim.keymap.del

-- LazyVim's plain <leader>l map would make <leader>ll and <leader>le wait for timeoutlen.
pcall(del, "n", "<leader>l")
map("n", "<leader>ll", "<Cmd>Lazy<CR>", { desc = "Lazy" })
map("n", "<leader>le", "<Cmd>LazyExtras<CR>", { desc = "Lazy Extras" })

-- From Primeagen and https://vineeth.io/posts/neovim-setup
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

-- NOTE: Interesting stuff https://www.reddit.com/r/neovim/comments/1h7f0bz/share_your_coolest_keymap/
map("n", "yc", "yygccp", { desc = "Duplicate a line and comment out the first line", remap = true })

-- inspired by helix, tbh
map({ "n", "x" }, "gl", "$", { remap = true, desc = "Go to last character of the line" })
map({ "n", "x" }, "gh", "^", { remap = true, desc = "Go to first character of the line" })

map("n", "]p", "]p`[=`]", { desc = "Paste after and format" })
map("n", "[p", "[p`[=`]", { desc = "Paste before and format" })

map("x", "]p", "p`[=`]`[", { desc = "Replace selection and format" })
map("x", "[p", "P`[=`]`[", { desc = "Replace selection and format" })

-- Replace selection and format without overwriting the clipboard (visual P keeps the register)
map("x", "<leader>p", "P`[=`]`[", { desc = "Replace selection and format" })

-- Delete visual selection without overwriting the clipboard
map("x", "<leader>d", '"_d', { desc = "Delete selection" })

-- Change visual selection without overwriting the clipboard
map("x", "<leader>c", '"_c', { desc = "Change selection" })
