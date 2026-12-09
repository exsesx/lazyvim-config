if vim.g.vscode then
  return
end

vim.api.nvim_create_autocmd("FileType", { pattern = "markdown", command = "setlocal nospell" })

-- do not add comment on the new line if the previous line is commented
vim.api.nvim_create_autocmd("BufEnter", {
  pattern = "*",
  callback = function()
    vim.opt_local.formatoptions:remove("c")
    vim.opt_local.formatoptions:remove("r")
    vim.opt_local.formatoptions:remove("o")
  end,
})

-- Disable bashls diagnostics for .env files.
vim.api.nvim_create_autocmd("BufEnter", {
  pattern = { ".env", ".env.*" },
  callback = function(args)
    vim.diagnostic.enable(false, { bufnr = args.buf })
  end,
})

-- Defer built-in 0.12+/0.13 LSP features until the first LSP client attaches
-- so `vim.lsp` is not eagerly loaded during startup.
vim.api.nvim_create_autocmd("LspAttach", {
  once = true,
  callback = function()
    vim.lsp.document_color.enable(true, { style = "virtual" })
    vim.lsp.linked_editing_range.enable()
    vim.o.foldtext = vim.lsp.foldtext
  end,
})
