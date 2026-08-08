if vim.g.vscode then
  return
end

local map = vim.keymap.set

-- NOTE: copy file reference path and paste
-- handy tool, especially with lewis6991/fileline.nvim (../../plugins/fileline.lua)

map("n", "<leader>xa", function()
  local file = vim.fn.expand("%:p")
  local line = vim.fn.line(".")
  local text = file .. ":" .. line
  vim.fn.setreg("+", text)
  vim.notify("Copied absolute path: " .. text, vim.log.levels.INFO)
end, { desc = "Copy absolute file path and line number to clipboard" })

map("v", "<leader>xa", function()
  local file = vim.fn.expand("%:p")
  local start_pos = vim.fn.getpos("v")
  local end_pos = vim.fn.getpos(".")
  local start_line = math.min(start_pos[2], end_pos[2])
  local end_line = math.max(start_pos[2], end_pos[2])
  local text = file .. ":" .. start_line .. "-" .. end_line
  vim.fn.setreg("+", text)
  vim.notify("Copied absolute path: " .. text, vim.log.levels.INFO)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
end, { desc = "Copy absolute file path with line range to clipboard" })

map("n", "<leader>xy", function()
  local file = vim.fn.expand("%:.")
  local line = vim.fn.line(".")
  local text = file .. ":" .. line
  vim.fn.setreg("+", text)
  vim.notify("Copied: " .. text, vim.log.levels.INFO)
end, { desc = "Copy file path and line number to clipboard" })

map("v", "<leader>xy", function()
  local file = vim.fn.expand("%:.")
  local start_pos = vim.fn.getpos("v")
  local end_pos = vim.fn.getpos(".")
  local start_line = math.min(start_pos[2], end_pos[2])
  local end_line = math.max(start_pos[2], end_pos[2])
  local text = file .. ":" .. start_line .. "-" .. end_line
  vim.fn.setreg("+", text)
  vim.notify("Copied: " .. text, vim.log.levels.INFO)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
end, { desc = "Copy file path with line range to clipboard" })

map("n", "<leader>xo", function()
  local input = vim.fn.getreg("+")
  if input == "" then
    vim.notify("Clipboard is empty", vim.log.levels.ERROR)
    return
  end
  -- Handle both :123 and :L123-456 formats, use first line for navigation
  local lnum = input:match(":L(%d+)%-") or input:match(":(%d+)$")
  local filepath = lnum and input:match("^(.+):L?%d+") or input
  if vim.fn.filereadable(filepath) == 1 or vim.fn.isdirectory(filepath) == 1 then
    vim.cmd("edit " .. vim.fn.fnameescape(filepath))
    if lnum then
      vim.api.nvim_win_set_cursor(0, { tonumber(lnum), 0 })
    end
  else
    vim.notify("Invalid file or directory: " .. filepath, vim.log.levels.ERROR)
  end
end, { noremap = true, desc = "Go to location in clipboard" })
