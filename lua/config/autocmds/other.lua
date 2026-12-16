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

local image_render_modes = { n = true, c = true, t = true }

vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = { "markdown", "markdown.mdx", "norg", "org", "rmd" },
  once = true,
  callback = function()
    if vim.g.lite_mode then
      return
    end

    local ok_inline, inline = pcall(require, "snacks.image.inline")
    local ok_placement, placement = pcall(require, "snacks.image.placement")
    if not (ok_inline and ok_placement) then
      return
    end

    local orig_render = placement._render
    placement._render = function(self, extmarks)
      if self.opts and self.opts.inline and not image_render_modes[vim.fn.mode():sub(1, 1)] then
        self.hidden = true
        if self._state then
          self._state.hidden = true
        end
      end

      if self.hidden and self.opts and self.opts.inline then
        for _, extmark in ipairs(extmarks) do
          extmark.virt_lines = nil
        end
      end

      return orig_render(self, extmarks)
    end

    local orig_conceal = inline.conceal
    inline.conceal = function(self)
      if not image_render_modes[vim.fn.mode():sub(1, 1)] then
        for _, img in pairs(self.imgs) do
          img:hide()
        end

        return
      end

      return orig_conceal(self)
    end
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

vim.api.nvim_create_autocmd("LspDetach", {
  group = group,
  callback = function(args)
    if not vim.b[args.buf].lsp_foldtext then
      return
    end

    local detaching = args.data and args.data.client_id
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

local lsp_progress_last = {}
local lsp_progress_throttle_ns = 100 * 1e6

vim.api.nvim_create_autocmd("LspProgress", {
  group = group,
  callback = function(ev)
    local data = ev.data
    local params = data and data.params
    local value = params and params.value
    if type(value) ~= "table" or type(value.kind) ~= "string" then
      return
    end

    local id = ("lsp.%d.%s"):format(data.client_id or 0, tostring(params.token))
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

    local message = value.message or (value.kind == "end" and "done" or "")
    vim.api.nvim_echo({ { message } }, false, {
      id = id,
      kind = "progress",
      source = "vim.lsp",
      title = value.title,
      status = value.kind ~= "end" and "running" or "success",
      percent = percent,
    })
    vim.cmd.redrawstatus()
  end,
})
