local map = vim.keymap.set

-- NOTE: ../autocmds/diffclipboard.lua
map({ "n", "x" }, "<leader>ghc", ":DiffClipboard<CR>", { desc = "Compare with Clipboard" })
