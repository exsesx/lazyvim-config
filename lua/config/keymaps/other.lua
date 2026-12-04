local map = vim.keymap.set
local del = vim.keymap.del

map("n", "<C-d>", "<C-d>zz", { desc = "Half page down and center" })
map("n", "<C-u>", "<C-u>zz", { desc = "Half page up and center" })

-- remove debug -> eval
-- https://github.com/LazyVim/LazyVim/blob/25abbf546d564dc484cf903804661ba12de45507/lua/lazyvim/plugins/extras/dap/core.lua#L87
del("v", "<leader>de")

-- Terminal formatting, diagnostics, and rename aliases.
map("n", "<leader>ld", "<leader>cd", { desc = "Line Diagnostics", remap = true })
map({ "n", "v" }, "<leader>lf", "<leader>cf", { desc = "Format", remap = true })

map("n", "<leader>lr", "<leader>cr", { desc = "Rename (inc-rename.nvim)", remap = true })
map("n", "<leader>lR", "<leader>cR", { desc = "Rename File", remap = true })
