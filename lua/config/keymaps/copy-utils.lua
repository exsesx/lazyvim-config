local map = vim.keymap.set

local function copy_reference(absolute, visual)
  if vim.api.nvim_buf_get_name(0) == "" then
    vim.notify("Buffer has no file path to copy", vim.log.levels.WARN)

    return
  end

  local file = vim.fn.expand(absolute and "%:p" or "%:.")
  local line = vim.fn.line(".")
  local location = tostring(line)

  if visual then
    local anchor = vim.fn.line("v")
    location = math.min(anchor, line) .. "-" .. math.max(anchor, line)
  end

  local text = file .. ":" .. location
  vim.fn.setreg("+", text)
  vim.notify("Copied: " .. text, vim.log.levels.INFO)

  if visual then
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "n", false)
  end
end

for _, reference in ipairs({
  { key = "<leader>xa", absolute = true, label = "absolute file path" },
  { key = "<leader>xy", absolute = false, label = "file path" },
}) do
  map("n", reference.key, function()
    copy_reference(reference.absolute, false)
  end, { desc = "Copy " .. reference.label .. " and line number to clipboard" })

  map("x", reference.key, function()
    copy_reference(reference.absolute, true)
  end, { desc = "Copy " .. reference.label .. " with line range to clipboard" })
end

local function exists(path)
  return vim.fn.filereadable(path) == 1 or vim.fn.isdirectory(path) == 1
end

map("n", "<leader>xo", function()
  local input = vim.trim(vim.fn.getreg("+"))
  if input == "" then
    vim.notify("Clipboard is empty", vim.log.levels.ERROR)

    return
  end

  local path, line, col = input, nil, nil
  if input:match("^file://") then
    local uri_base, fragment = input:match("^([^#]+)#(.*)$")
    if uri_base then
      line = fragment:match("^L?(%d+)%-L?%d+$") or fragment:match("^L?(%d+)$")
      if not line then
        vim.notify("Invalid file or directory: " .. input, vim.log.levels.ERROR)
        return
      end
    else
      uri_base = input
    end

    local ok_uri, decoded = pcall(vim.uri.to_fname, uri_base)
    path = ok_uri and decoded or nil
  elseif not exists(input) then
    path, line, col = input:match("^(.+):(%d+):(%d+)$")
    if not path then
      path, line = input:match("^(.+):L?(%d+)%-L?%d+$")
    end
    if not path then
      path, line = input:match("^(.+):L?(%d+)$")
    end
  end

  if not path or not exists(path) then
    vim.notify("Invalid file or directory: " .. input, vim.log.levels.ERROR)

    return
  end

  local ok, err = pcall(vim.cmd, "edit " .. vim.fn.fnameescape(path))
  if not ok then
    vim.notify("Could not open reference: " .. tostring(err), vim.log.levels.ERROR)

    return
  end

  if line then
    local target_line = math.max(1, math.min(tonumber(line), vim.api.nvim_buf_line_count(0)))
    local target_col = 0
    if col then
      local line_text = vim.api.nvim_buf_get_lines(0, target_line - 1, target_line, false)[1] or ""
      target_col = math.max(0, math.min(tonumber(col) - 1, math.max(#line_text - 1, 0)))
    end
    vim.api.nvim_win_set_cursor(0, { target_line, target_col })
  end
end, { desc = "Go to location in clipboard" })
