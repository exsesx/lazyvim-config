local jj = require("config.jj")

local M = {}

local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")
local buf_cache = {}

local mode_map = {
  n = { label = "NORMAL", hl = "Normal" },
  no = { label = "O-PENDING", hl = "Normal" },
  nov = { label = "O-PENDING", hl = "Normal" },
  noV = { label = "O-PENDING", hl = "Normal" },
  ["no\22"] = { label = "O-PENDING", hl = "Normal" },
  niI = { label = "NORMAL", hl = "Normal" },
  niR = { label = "NORMAL", hl = "Normal" },
  niV = { label = "NORMAL", hl = "Normal" },
  nt = { label = "NORMAL", hl = "Normal" },
  i = { label = "INSERT", hl = "Insert" },
  ic = { label = "INSERT", hl = "Insert" },
  ix = { label = "INSERT", hl = "Insert" },
  v = { label = "VISUAL", hl = "Visual" },
  V = { label = "V-LINE", hl = "Visual" },
  ["\22"] = { label = "V-BLOCK", hl = "Visual" },
  s = { label = "SELECT", hl = "Visual" },
  S = { label = "S-LINE", hl = "Visual" },
  ["\19"] = { label = "S-BLOCK", hl = "Visual" },
  R = { label = "REPLACE", hl = "Replace" },
  Rc = { label = "REPLACE", hl = "Replace" },
  Rx = { label = "REPLACE", hl = "Replace" },
  Rv = { label = "V-REPLACE", hl = "Replace" },
  c = { label = "COMMAND", hl = "Command" },
  cv = { label = "EX", hl = "Command" },
  r = { label = "PROMPT", hl = "Replace" },
  rm = { label = "MORE", hl = "Command" },
  ["r?"] = { label = "CONFIRM", hl = "Command" },
  ["!"] = { label = "SHELL", hl = "Terminal" },
  t = { label = "TERMINAL", hl = "Terminal" },
}

local hidden_filetypes = {
  dashboard = true,
  snacks_dashboard = true,
}

local function escape(str)
  return (str:gsub("%%", "%%%%"))
end

local function compute_buf_info(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  local ft = vim.bo[buf].filetype
  local icon = ""
  local icon_hl = "PhaseStlText"

  if ft ~= "" then
    local ok, mini = pcall(require, "mini.icons")
    if ok then
      icon, icon_hl = mini.get("filetype", ft)
    end
  end

  local root = ""
  local rel = name
  if name ~= "" then
    if name:match("^[%a][%w+.-]*://") then
      rel = name
    else
      local root_dir
      if vim.g.lite_mode then
        root_dir = vim.uv.cwd()
      else
        root_dir = _G.LazyVim and LazyVim.root and LazyVim.root.get({ buf = buf }) or vim.uv.cwd()
      end

      if root_dir and root_dir ~= "" then
        root = vim.fs.basename(root_dir)
        if name:find(root_dir .. "/", 1, true) == 1 then
          rel = name:sub(#root_dir + 2)
        else
          rel = vim.fn.fnamemodify(name, ":~:.")
        end
      else
        rel = vim.fn.fnamemodify(name, ":~:.")
      end

      local parts = vim.split(rel, "/", { plain = true })
      if #parts > 4 then
        rel = parts[1] .. "/…/" .. parts[#parts - 1] .. "/" .. parts[#parts]
      end
    end
  end

  return {
    icon = icon or "",
    icon_hl = icon_hl or "PhaseStlText",
    root = root,
    path = rel,
  }
end

local function get_buf_info(buf)
  local info = buf_cache[buf]
  if not info then
    info = compute_buf_info(buf)
    buf_cache[buf] = info
  end

  return info
end

local function vcs_segment(cols, pill_hl)
  local label = jj.label()
  if label ~= "" then
    if cols < 75 then
      label = label:match("^(%S+%s+%S+)") or label
    end

    return "%#" .. pill_hl .. "# " .. escape(label) .. " "
  end

  local branch = vim.b.gitsigns_head or vim.g.gitsigns_head
  if branch and branch ~= "" then
    if cols < 90 and #branch > 16 then
      branch = branch:sub(1, 15) .. "…"
    end

    return "%#" .. pill_hl .. "#  " .. escape(branch) .. " "
  end

  return ""
end

local function diagnostics_segment(buf)
  local counts = vim.diagnostic.count(buf)
  local parts = {}
  local icons = _G.LazyVim and LazyVim.config and LazyVim.config.icons.diagnostics
    or {
      Error = "E",
      Warn = "W",
      Info = "I",
      Hint = "H",
    }

  local e = counts[vim.diagnostic.severity.ERROR] or 0
  local w = counts[vim.diagnostic.severity.WARN] or 0
  local i = counts[vim.diagnostic.severity.INFO] or 0
  local h = counts[vim.diagnostic.severity.HINT] or 0

  if e > 0 then
    parts[#parts + 1] = "%#PhaseStlError#" .. icons.Error .. e
  end
  if w > 0 then
    parts[#parts + 1] = "%#PhaseStlWarn#" .. icons.Warn .. w
  end
  if i > 0 then
    parts[#parts + 1] = "%#PhaseStlInfo#" .. icons.Info .. i
  end
  if h > 0 then
    parts[#parts + 1] = "%#PhaseStlHint#" .. icons.Hint .. h
  end

  if #parts == 0 then
    return ""
  end

  return " " .. table.concat(parts, " ")
end

local function diff_segment(cols)
  if cols < 100 then
    return ""
  end

  local gs = vim.b.gitsigns_status_dict
  if not gs then
    return ""
  end

  local icons = _G.LazyVim and LazyVim.config and LazyVim.config.icons.git
    or {
      added = "+",
      modified = "~",
      removed = "-",
    }

  local parts = {}
  if (gs.added or 0) > 0 then
    parts[#parts + 1] = "%#PhaseStlAdd#" .. icons.added .. gs.added
  end
  if (gs.changed or 0) > 0 then
    parts[#parts + 1] = "%#PhaseStlChange#" .. icons.modified .. gs.changed
  end
  if (gs.removed or 0) > 0 then
    parts[#parts + 1] = "%#PhaseStlDelete#" .. icons.removed .. gs.removed
  end

  if #parts == 0 then
    return ""
  end

  return table.concat(parts, " ") .. " "
end

local function progress_label()
  local cur = vim.fn.line(".")
  local total = vim.fn.line("$")
  if vim.fn.line("w0") <= 1 and vim.fn.line("w$") >= total then
    return "All"
  end
  if cur <= 1 then
    return "Top"
  end
  if cur >= total then
    return "Bot"
  end

  return math.floor(cur * 100 / total) .. "%%"
end

local function showcmd_segment()
  local ok, res = pcall(vim.api.nvim_eval_statusline, "%S", {})
  if not ok or type(res) ~= "table" or not res.str or res.str == "" then
    return ""
  end

  local str = res.str
  if vim.g.mapleader == " " then
    str = str:gsub("^<20>", "<leader>")
  end
  str = str:gsub("<20>", "<Space>")

  return "%#PhaseStlDim#" .. escape(str) .. " "
end

local function search_segment()
  if vim.v.hlsearch == 0 then
    return ""
  end

  local ok, count = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 50 })
  if not ok or type(count) ~= "table" or (count.total or 0) == 0 then
    return ""
  end

  local total = count.incomplete == 1 and "?"
    or (count.total > (count.maxcount or 999) and (count.maxcount .. "+") or tostring(count.total))

  return "%#PhaseStlDim#[" .. count.current .. "/" .. total .. "] "
end

local function ensure_default_highlights()
  local h = vim.api.nvim_set_hl
  local fallbacks = {
    PhaseStlText = { link = "StatusLine", default = true },
    PhaseStlDim = { link = "Comment", default = true },
    PhaseStlError = { link = "DiagnosticError", default = true },
    PhaseStlWarn = { link = "DiagnosticWarn", default = true },
    PhaseStlInfo = { link = "DiagnosticInfo", default = true },
    PhaseStlHint = { link = "DiagnosticHint", default = true },
    PhaseStlAdd = { link = "DiffAdd", default = true },
    PhaseStlChange = { link = "DiffChange", default = true },
    PhaseStlDelete = { link = "DiffDelete", default = true },
    PhaseStlRec = { link = "DiagnosticError", default = true },
    PhaseStlProgress = { link = "Comment", default = true },
  }
  for name, spec in pairs(fallbacks) do
    h(0, name, spec)
  end

  for _, mode_name in ipairs({ "Normal", "Insert", "Visual", "Replace", "Command", "Terminal" }) do
    h(0, "PhaseStlMode" .. mode_name, { link = "StatusLine", default = true })
    h(0, "PhaseStlModeCap" .. mode_name, { link = "StatusLine", default = true })
    h(0, "PhaseStlModePill" .. mode_name, { link = "StatusLineNC", default = true })
  end
end

function M.render()
  local buf = vim.api.nvim_get_current_buf()
  if hidden_filetypes[vim.bo[buf].filetype] then
    return ""
  end

  local cols = vim.o.columns
  local raw_mode = vim.api.nvim_get_mode().mode
  local mode = mode_map[raw_mode]
    or mode_map[raw_mode:sub(1, 1)]
    or { label = "NORMAL", hl = "Normal" }
  local mode_text = cols < 90 and mode.label:sub(1, 1) or mode.label

  local left = {
    "%#PhaseStlModeCap" .. mode.hl .. "#",
    "%#PhaseStlMode" .. mode.hl .. "#" .. mode_text .. " ",
    "%#StatusLine#",
  }

  local pill_hl = "PhaseStlModePill" .. mode.hl
  local vcs = vcs_segment(cols, pill_hl)
  if vcs ~= "" then
    left[#left + 1] = vcs .. "%#StatusLine#"
  end

  local info = get_buf_info(buf)
  if cols >= 100 and info.root ~= "" then
    left[#left + 1] = " %#PhaseStlDim#" .. escape(info.root)
  end

  local diag = diagnostics_segment(buf)
  if diag ~= "" then
    left[#left + 1] = diag
  end

  if info.path ~= "" then
    local icon = info.icon ~= "" and ("%#" .. info.icon_hl .. "#" .. info.icon .. " ") or ""
    local flags = ""
    if vim.bo[buf].modified then
      flags = " [+]"
    elseif vim.bo[buf].readonly then
      flags = " [-]"
    end

    left[#left + 1] = " "
      .. icon
      .. "%<%#PhaseStlText#"
      .. escape(info.path)
      .. "%#PhaseStlDim#"
      .. flags
  end

  local right = {}

  local search = search_segment()
  if search ~= "" then
    right[#right + 1] = search
  end

  local showcmd = showcmd_segment()
  if showcmd ~= "" then
    right[#right + 1] = showcmd
  end

  local rec = vim.fn.reg_recording()
  if rec ~= "" then
    right[#right + 1] = "%#PhaseStlRec#● @" .. escape(rec) .. " "
  end

  if vim.ui and vim.ui.progress_status then
    local prog = vim.ui.progress_status()
    if prog and prog ~= "" then
      right[#right + 1] = "%#PhaseStlProgress#" .. escape(prog) .. " "
    end
  end

  if package.loaded["dap"] then
    local status = require("dap").status()
    if status and status ~= "" then
      right[#right + 1] = "%#PhaseStlWarn# " .. escape(status) .. " "
    end
  end

  local diff = diff_segment(cols)
  if diff ~= "" then
    right[#right + 1] = diff
  end

  local y_items = {}
  local mc_count = #vim.api.nvim_buf_get_extmarks(buf, mc_ns, 0, -1, {})
  if mc_count > 0 then
    y_items[#y_items + 1] = string.format("MC %d%s", mc_count + 1, vim.o.follow and "=" or "")
  end

  if vim.wo.winpinned then
    y_items[#y_items + 1] = "󰐃"
  end

  if cols >= 65 then
    y_items[#y_items + 1] = progress_label()
  end

  if #y_items > 0 then
    right[#right + 1] = "%#" .. pill_hl .. "# " .. table.concat(y_items, "  ") .. " "
  end

  right[#right + 1] = "%#PhaseStlMode" .. mode.hl .. "# %l:%c"
  right[#right + 1] = "%#PhaseStlModeCap" .. mode.hl .. "#%#StatusLine#"

  return table.concat(left) .. "%#StatusLine# %=" .. table.concat(right)
end

function M.invalidate(buf)
  if buf then
    buf_cache[buf] = nil
  else
    buf_cache = {}
  end
end

function M.setup()
  if M._ready then
    return
  end

  M._ready = true
  ensure_default_highlights()
  jj.setup_autocmds()

  vim.o.laststatus = 3
  vim.o.statusline = "%!v:lua.require('config.statusline').render()"

  local group = vim.api.nvim_create_augroup("PhaseStatusline", { clear = true })

  vim.api.nvim_create_autocmd(
    { "BufEnter", "BufFilePost", "BufWritePost", "FileType", "LspAttach" },
    {
      group = group,
      callback = function(ev)
        buf_cache[ev.buf] = nil
      end,
    }
  )

  vim.api.nvim_create_autocmd("BufDelete", {
    group = group,
    callback = function(ev)
      buf_cache[ev.buf] = nil
    end,
  })

  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function()
      buf_cache = {}
    end,
  })

  vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave" }, {
    group = group,
    callback = function()
      vim.schedule(vim.cmd.redrawstatus)
    end,
  })

  vim.api.nvim_create_autocmd("DiagnosticChanged", {
    group = group,
    callback = function()
      vim.cmd.redrawstatus()
    end,
  })

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "GitSignsUpdate",
    callback = function()
      vim.cmd.redrawstatus()
    end,
  })
end

return M
