local map = vim.keymap.set
local ns = vim.api.nvim_create_namespace("nvim.multicursor")

local function get_cursors(buf)
  return vim.api.nvim_buf_get_extmarks(buf or 0, ns, 0, -1, {})
end

local function has_cursors(buf)
  return #get_cursors(buf) > 0
end

local function clear_cursors()
  vim.api.nvim_buf_clear_namespace(0, ns, 0, -1)
  vim.o.follow = false
  vim.b.mc_match_pattern = nil
end

local function add_cursor_at(row0, col0)
  vim.api.nvim_buf_set_extmark(0, ns, row0, col0, {})
end

local function set_cursor_clamped(row1, col0)
  local line = vim.api.nvim_buf_get_lines(0, row1 - 1, row1, false)[1] or ""
  local max_col = math.max(#line - 1, 0)
  vim.api.nvim_win_set_cursor(0, { row1, math.min(col0, max_col) })
end

local function add_line_cursor(delta)
  if vim.v.cascading then
    return
  end

  local row1, col0 = unpack(vim.api.nvim_win_get_cursor(0))
  local target_row = row1 + delta
  local line_count = vim.api.nvim_buf_line_count(0)
  if target_row < 1 or target_row > line_count then
    return
  end

  add_cursor_at(row1 - 1, col0)
  set_cursor_clamped(target_row, col0)
end

local function active_match_pattern()
  local mode = vim.fn.mode()
  if mode == "v" or mode == "V" or mode == "\22" then
    local start_pos = vim.fn.getpos("v")
    local end_pos = vim.fn.getpos(".")
    local region = vim.fn.getregion(start_pos, end_pos, { type = mode })
    local text = region[1] or ""
    if #region > 1 or text == "" then
      return nil
    end

    local first_row, first_col
    if start_pos[2] < end_pos[2] or (start_pos[2] == end_pos[2] and start_pos[3] <= end_pos[3]) then
      first_row, first_col = start_pos[2], start_pos[3] - 1
    else
      first_row, first_col = end_pos[2], end_pos[3] - 1
    end

    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
    vim.api.nvim_win_set_cursor(0, { first_row, math.max(first_col, 0) })

    local pattern = "\\C\\V" .. vim.fn.escape(text, "\\")
    vim.b.mc_match_pattern = pattern
    return pattern
  end

  if has_cursors() and vim.b.mc_match_pattern then
    return vim.b.mc_match_pattern
  end

  local word = vim.fn.expand("<cword>")
  if word == "" then
    return nil
  end

  local pattern = "\\C\\V\\<" .. vim.fn.escape(word, "\\") .. "\\>"

  local row1, col0 = unpack(vim.api.nvim_win_get_cursor(0))
  for _, match in ipairs(vim.fn.matchbufline("%", pattern, row1, row1)) do
    local start_col = match.byteidx
    local end_col = start_col + #match.text
    if col0 >= start_col and col0 < end_col then
      vim.api.nvim_win_set_cursor(0, { row1, start_col })
      vim.b.mc_match_pattern = pattern

      return pattern
    end
  end

  return nil
end

local function occupied_positions(include_primary)
  local occupied = {}
  local count = 0
  for _, mark in ipairs(get_cursors(0)) do
    local key = (mark[2] + 1) .. ":" .. mark[3]
    if not occupied[key] then
      occupied[key] = true
      count = count + 1
    end
  end

  if include_primary then
    local row1, col0 = unpack(vim.api.nvim_win_get_cursor(0))
    local key = row1 .. ":" .. col0
    if not occupied[key] then
      occupied[key] = true
      count = count + 1
    end
  end

  return occupied, count
end

local function match_step(direction, keep_current)
  if vim.v.cascading then
    return
  end

  local pattern = active_match_pattern()
  if not pattern then
    return
  end

  local view = vim.fn.winsaveview()
  local row1, col0 = unpack(vim.api.nvim_win_get_cursor(0))
  local occupied, occupied_count = occupied_positions(true)
  local flags = direction > 0 and "w" or "bw"

  for _ = 1, occupied_count + 1 do
    local pos = vim.fn.searchpos(pattern, flags)
    local match_row = pos[1]
    local match_col0 = pos[2] - 1
    if match_row == 0 or (match_row == row1 and match_col0 == col0) then
      break
    end

    if not occupied[match_row .. ":" .. match_col0] then
      if keep_current then
        add_cursor_at(row1 - 1, col0)
      end

      vim.api.nvim_win_set_cursor(0, { match_row, match_col0 })

      return
    end
  end

  vim.fn.winrestview(view)
end

local function match_all()
  if vim.v.cascading then
    return
  end

  local pattern = active_match_pattern()
  if not pattern then
    return
  end

  local row1, col0 = unpack(vim.api.nvim_win_get_cursor(0))
  local matches = vim.fn.matchbufline("%", pattern, 1, "$")
  for _, match in ipairs(matches) do
    if not (match.lnum == row1 and match.byteidx == col0) then
      add_cursor_at(match.lnum - 1, match.byteidx)
    end
  end
end

map("n", "<M-up>", function()
  add_line_cursor(-1)
end, { desc = "Add cursor above" })

map("n", "<M-down>", function()
  add_line_cursor(1)
end, { desc = "Add cursor below" })

map({ "n", "x" }, "<C-n>", function()
  match_step(1, true)
end, { desc = "Add matching cursor" })

map({ "n", "x" }, "g<C-a>", function()
  if has_cursors() then
    return "g<C-a>"
  end

  local ok, dial = pcall(require, "dial.map")
  if not ok then
    return "g<C-a>"
  end

  local visual = vim.fn.mode():find("^[vV\22]") ~= nil
  local group = (vim.g.dials_by_ft or {})[vim.bo.filetype] or "default"

  return visual and dial.inc_gvisual(group) or dial.inc_gnormal(group)
end, { expr = true, desc = "Number cursors or increment" })

local function decrement()
  local count = vim.v.count > 0 and tostring(vim.v.count) or ""
  local ok, dial = pcall(require, "dial.map")
  if not ok then
    vim.api.nvim_feedkeys(count .. vim.keycode("<C-x>"), "ni", false)

    return
  end

  local mode = vim.fn.mode()
  local visual = mode == "v" or mode == "V" or mode == "\22"
  local group = (vim.g.dials_by_ft or {})[vim.bo.filetype] or "default"
  local keys = visual and dial.dec_visual(group) or dial.dec_normal(group)
  vim.api.nvim_feedkeys(count .. vim.keycode(keys), "ni", false)
end

map({ "n", "x" }, "<C-x>", function()
  if has_cursors() then
    match_step(1, false)

    return
  end

  decrement()
end, { desc = "Skip matching cursor or decrement" })

map({ "n", "x" }, "<C-p>", function()
  match_step(-1, true)
end, { desc = "Add previous matching cursor" })

map({ "n", "x" }, "g<C-n>", match_all, { desc = "Add all matching cursors" })

map({ "n", "x" }, "<leader>mt", "Q", { desc = "Toggle cursor" })
map("n", "<leader>mf", "q=", { desc = "Toggle follow mode" })
map("n", "<leader>mn", "]C", { desc = "Next cursor" })
map("n", "<leader>mp", "[C", { desc = "Previous cursor" })
map("n", "<leader>mr", "gQ", { desc = "Restore cleared cursors" })
map("n", "<leader>mc", clear_cursors, { desc = "Clear cursors" })

map("n", "<Esc>", function()
  if has_cursors() or vim.o.follow then
    clear_cursors()
    return ""
  end

  vim.cmd("noh")
  if _G.LazyVim and LazyVim.cmp and LazyVim.cmp.actions then
    LazyVim.cmp.actions.snippet_stop()
  end

  return "<Esc>"
end, { desc = "Escape: clear cursors or search highlight", expr = true })
