local api = vim.api

local M = {}

local function set_gutter(win, value)
  api.nvim_set_option_value("statuscolumn", value, { scope = "local", win = win })
end

local function pad(ui, messages)
  local win = ui.wins.msg
  if not api.nvim_win_is_valid(win) or api.nvim_win_get_config(win).hide then
    return
  end

  local width = api.nvim_win_get_width(win) + 2
  if width > vim.o.columns - 2 then
    return
  end

  set_gutter(win, " ")
  api.nvim_win_resize(win, width, -1)
  messages.msg.width = width
end

function M.setup()
  local ui = require("vim._core.ui2")
  local messages = ui.msg
  if not messages then
    return
  end

  local show_msg = assert(messages.show_msg)

  messages.show_msg = function(target, ...)
    if target ~= "msg" then
      return show_msg(target, ...)
    end

    if api.nvim_win_is_valid(ui.wins.msg) then
      set_gutter(ui.wins.msg, "")
    end

    show_msg(target, ...)
    pad(ui, messages)
  end
end

return M
