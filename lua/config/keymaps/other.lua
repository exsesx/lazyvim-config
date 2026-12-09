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

-- Neovim 0.13 window, buffer-cwd, and persistent/remote session shortcuts.
map("n", "<leader>wp", function()
  vim.wo.winpinned = not vim.wo.winpinned
  vim.notify(vim.wo.winpinned and "Window pinned" or "Window unpinned", vim.log.levels.INFO)
end, { desc = "Toggle Window Pin" })

map("n", "<leader>bc", function()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" then
    vim.notify("Buffer has no file path for :bcd", vim.log.levels.WARN)
    return
  end

  local dir = vim.fs.dirname(file)
  vim.cmd.bcd(vim.fn.fnameescape(dir))
  vim.notify("Buffer cwd: " .. dir, vim.log.levels.INFO)
end, { desc = "Buffer Directory (:bcd)" })

map("n", "<leader>bC", function()
  vim.cmd("bcd!")
  vim.notify("Unset buffer cwd", vim.log.levels.INFO)
end, { desc = "Unset Buffer Directory (:bcd!)" })

map("n", "<leader>qc", "<Cmd>connect<CR>", { desc = "Connect Server / SSH" })
map("n", "<leader>qD", "<Cmd>detach!<CR>", { desc = "Detachable Session (:detach!)" })
map("n", "<leader>qr", "<Cmd>restart<CR>", { desc = "Restart (Restore Session)" })
