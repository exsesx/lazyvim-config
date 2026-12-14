local map = vim.keymap.set

map({ "n", "x" }, "<leader>ghc", ":DiffClipboard<CR>", { desc = "Compare with Clipboard" })
