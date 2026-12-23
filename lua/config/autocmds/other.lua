local group = vim.api.nvim_create_augroup("user_other", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = { "markdown", "markdown.mdx" },
  callback = function()
    vim.opt_local.spell = false
    vim.opt_local.breakindent = true
    vim.opt_local.breakindentopt = "list:-1"
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = "*",
  callback = function()
    vim.opt_local.formatoptions:remove("c")
    vim.opt_local.formatoptions:remove("r")
    vim.opt_local.formatoptions:remove("o")
  end,
})

vim.api.nvim_create_autocmd("BufEnter", {
  group = group,
  pattern = { ".env", ".env.*" },
  callback = function(args)
    vim.diagnostic.enable(false, { bufnr = args.buf })
  end,
})

local yank_group = vim.api.nvim_create_augroup("lazyvim_highlight_yank", { clear = true })

vim.api.nvim_create_autocmd({ "TextYankPost", "TextPutPost" }, {
  group = yank_group,
  callback = function()
    vim.hl.hl_op({ higroup = "Visual" })
  end,
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = group,
  once = true,
  callback = function()
    vim.lsp.document_color.enable(true, nil, { style = "virtual" })
    vim.lsp.linked_editing_range.enable()
  end,
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = group,
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data and args.data.client_id)
    if client and client.name == "marksman" then
      client.server_capabilities.semanticTokensProvider = nil
    end

    if not (client and client:supports_method("textDocument/foldingRange", args.buf)) then
      return
    end

    vim.b[args.buf].lsp_foldtext = true
    for _, win in ipairs(vim.fn.win_findbuf(args.buf)) do
      vim.api.nvim_win_call(win, function()
        LazyVim.set_default("foldtext", "v:lua.vim.lsp.foldtext()")
      end)
    end
  end,
})

vim.api.nvim_create_autocmd("BufWinEnter", {
  group = group,
  callback = function(args)
    if vim.b[args.buf].lsp_foldtext then
      LazyVim.set_default("foldtext", "v:lua.vim.lsp.foldtext()")
    elseif
      vim.api.nvim_get_option_value("foldtext", { scope = "local" }) == "v:lua.vim.lsp.foldtext()"
    then
      vim.api.nvim_set_option_value("foldtext", "", { scope = "local" })
    end
  end,
})

local lsp_progress_spinner =
  { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local lsp_progress_last = {}
local lsp_progress_tasks = {}
local lsp_progress_throttle_ns = 100 * 1e6

local function format_progress_bar(percent)
  local width = 10
  local filled = math.floor(percent * width / 100 + 0.5)
  local bar = ("━"):rep(filled) .. ("─"):rep(width - filled)

  return ("%s %3d%%"):format(bar, percent)
end

local function format_progress_line(task)
  local label_parts = {}
  if task.title and task.title ~= "" then
    label_parts[#label_parts + 1] = task.title
  end
  if task.message and task.message ~= "" then
    label_parts[#label_parts + 1] = task.message
  end

  local label = table.concat(label_parts, ": ")
  if label == "" then
    label = task.done and "done" or "working"
  end

  if task.percent ~= nil then
    local shown_percent = task.done and 100 or task.percent

    return format_progress_bar(shown_percent) .. " " .. label
  end

  if task.done and task.message ~= "done" then
    return label .. " (done)"
  end

  return label
end

local function clear_client_progress(client_id)
  local tasks = lsp_progress_tasks[client_id]
  if not tasks then
    return
  end

  for _, task in ipairs(tasks) do
    lsp_progress_last[task.id] = nil
    vim.api.nvim_echo({ { "" } }, false, {
      id = task.id,
      kind = "progress",
      source = "vim.lsp",
      title = task.title,
      status = "cancel",
    })
  end

  lsp_progress_tasks[client_id] = nil

  if _G.Snacks and Snacks.notifier then
    Snacks.notifier.hide("lsp_progress:" .. client_id)
  end
end

vim.api.nvim_create_autocmd("LspDetach", {
  group = group,
  callback = function(args)
    local detaching = args.data and args.data.client_id
    if detaching then
      local client = vim.lsp.get_client_by_id(detaching)
      local remaining = 0
      if client and type(client.attached_buffers) == "table" then
        for buf in pairs(client.attached_buffers) do
          if buf ~= args.buf then
            remaining = remaining + 1
          end
        end
      end

      if remaining == 0 then
        clear_client_progress(detaching)
      end
    end

    if not vim.b[args.buf].lsp_foldtext then
      return
    end

    for _, client in ipairs(vim.lsp.get_clients({ bufnr = args.buf })) do
      if
        client.id ~= detaching and client:supports_method("textDocument/foldingRange", args.buf)
      then
        return
      end
    end

    vim.b[args.buf].lsp_foldtext = nil
    for _, win in ipairs(vim.fn.win_findbuf(args.buf)) do
      vim.api.nvim_win_call(win, function()
        if
          vim.api.nvim_get_option_value("foldtext", { scope = "local" })
          == "v:lua.vim.lsp.foldtext()"
        then
          vim.api.nvim_set_option_value("foldtext", "", { scope = "local" })
        end
      end)
    end
  end,
})

vim.api.nvim_create_autocmd("LspProgress", {
  group = group,
  callback = function(ev)
    local data = ev.data
    local params = data and data.params
    local value = params and params.value
    if type(value) ~= "table" or type(value.kind) ~= "string" then
      return
    end

    local client_id = data.client_id or 0
    local id = ("lsp.%d.%s"):format(client_id, tostring(params.token))
    local now = vim.uv.hrtime()
    if value.kind == "report" then
      local last = lsp_progress_last[id]
      if last and (now - last) < lsp_progress_throttle_ns then
        return
      end

      lsp_progress_last[id] = now
    elseif value.kind == "end" then
      lsp_progress_last[id] = nil
    else
      lsp_progress_last[id] = now
    end

    local percent
    if type(value.percentage) == "number" then
      percent = math.max(0, math.min(100, math.floor(value.percentage + 0.5)))
    end

    local tasks = lsp_progress_tasks[client_id]
    if not tasks then
      tasks = {}
      lsp_progress_tasks[client_id] = tasks
    end

    local entry
    for _, existing in ipairs(tasks) do
      if existing.token == params.token then
        entry = existing
        break
      end
    end

    if not entry then
      entry = {
        token = params.token,
        id = id,
      }
      tasks[#tasks + 1] = entry
    end

    entry.title = value.title or entry.title
    entry.message = value.message or (value.kind == "end" and "done" or entry.message)
    if percent ~= nil then
      entry.percent = percent
    end
    entry.done = value.kind == "end"

    local lines = {}
    local active = {}
    for _, task in ipairs(tasks) do
      lines[#lines + 1] = format_progress_line(task)
      if not task.done then
        active[#active + 1] = task
      end
    end

    if #active > 0 then
      lsp_progress_tasks[client_id] = active
    else
      lsp_progress_tasks[client_id] = nil
    end

    vim.api.nvim_echo({ { format_progress_line(entry) } }, false, {
      id = id,
      kind = "progress",
      source = "vim.lsp",
      title = entry.title,
      status = entry.done and "success" or "running",
      percent = entry.percent,
    })

    if _G.Snacks and Snacks.notifier then
      local client = data.client_id and vim.lsp.get_client_by_id(data.client_id)
      local has_running = #active > 0
      Snacks.notifier.notify(table.concat(lines, "\n"), "info", {
        id = "lsp_progress:" .. client_id,
        title = client and client.name or "LSP",
        history = false,
        timeout = has_running and false or 1200,
        opts = function(notif)
          notif.icon = has_running
              and lsp_progress_spinner[math.floor(vim.uv.hrtime() / (1e6 * 80)) % #lsp_progress_spinner + 1]
            or " "
        end,
      })
    end
  end,
})
