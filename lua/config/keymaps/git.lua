local map = vim.keymap.set

-- NOTE: ../autocmds/diffclipboard.lua
map({ "n", "v" }, "<leader>ghc", ":DiffClipboard<CR>", { desc = "Compare with Clipboard" })
