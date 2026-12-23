local api = vim.api

local function check_queries()
  local seen = {}
  local count = 0
  for _, parser in ipairs(api.nvim_get_runtime_file("parser/*", true)) do
    local lang = vim.fn.fnamemodify(parser, ":t:r")
    for _, path in ipairs(api.nvim_get_runtime_file("queries/" .. lang .. "/*.scm", true)) do
      local group = vim.fn.fnamemodify(path, ":t:r")
      local key = lang .. "/" .. group
      if not seen[key] then
        local ok, query = pcall(vim.treesitter.query.get, lang, group)
        assert(ok and query, key .. ": " .. tostring(query))
        seen[key] = true
        count = count + 1
      end
    end
  end

  assert(seen["diff/highlights"] and seen["sql/context"], "Missing diff or SQL queries")
  io.stdout:write(("PASS %d Tree-sitter queries\n"):format(count))
end

local function check_lint(name, invalid, valid, expected)
  local lint = require("lint")
  local buf = api.nvim_create_buf(false, true)
  api.nvim_set_current_buf(buf)

  local function check(line, expect_error)
    api.nvim_buf_set_lines(buf, 0, -1, false, { line })
    lint.try_lint(name)

    local done = vim.wait(10000, function()
      local diagnostics = vim.diagnostic.get(buf, { namespace = lint.get_namespace(name) })
      if not expect_error then
        return #diagnostics == 0
      end

      for _, diagnostic in ipairs(diagnostics) do
        if diagnostic.code == expected or diagnostic.message:find(expected, 1, true) then
          return true
        end
      end

      return false
    end)
    assert(done, name .. " did not report or clear " .. expected)
  end

  check(invalid, true)
  check(valid, false)
  io.stdout:write("PASS " .. name .. " unsaved edits\n")
end

local function check_counter()
  api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
  require("lazy").load({ plugins = { "dial.nvim" } })
  local buf = api.nvim_create_buf(false, true)
  api.nvim_set_current_buf(buf)
  api.nvim_buf_set_lines(buf, 0, -1, false, { "a", "b", "c" })

  api.nvim_feedkeys(vim.keycode("<M-down><M-down>5g<C-a>"), "xt", false)
  local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
  assert(vim.deep_equal(lines, { "5a", "6b", "7c" }), "Counter produced " .. vim.inspect(lines))

  local x_cx = vim.fn.maparg("<C-x>", "x", false, true)
  assert(
    x_cx and x_cx.desc and x_cx.desc:find("cursor", 1, true),
    "Expected multicursor visual <C-x> to survive Dial loading, got " .. vim.inspect(x_cx)
  )
  io.stdout:write("PASS native multicursor counter and visual <C-x> with Dial loaded\n")
end

local function check_native_013()
  assert(
    vim.g.colors_name == "phase",
    "Expected phase colorscheme, got " .. tostring(vim.g.colors_name)
  )
  assert(vim.g.terminal_color_0 == "#444850", "Expected Phase Mocha ANSI palette loaded")
  assert(vim.o.showcmd == false, "Expected showcmd disabled to avoid double statusline redraws")
  assert(package.loaded["snacks.statuscolumn"] == nil, "snacks.statuscolumn should not load")
  assert(package.loaded["lualine"] == nil, "lualine should not load")

  local lsp_opts = LazyVim.opts("nvim-lspconfig")
  assert(
    not (lsp_opts.diagnostics and lsp_opts.diagnostics.virtual_lines),
    "Expected virtual_lines disabled to avoid duplicating virtual_text"
  )

  local buf = api.nvim_create_buf(false, true)
  api.nvim_set_current_buf(buf)
  vim.bo[buf].filetype = "lua"
  assert(vim.fn.maparg("]C", "n") == "", "]C should stay free for native multicursor")
  io.stdout:write("PASS native 0.13 theme, statusline, diagnostics, and ]C guard\n")
end

local function check_markdown_ergonomics()
  local label_hl = api.nvim_get_hl(0, { name = "@markup.link.label", link = false })
  local url_hl = api.nvim_get_hl(0, { name = "@markup.link.url.markdown_inline", link = false })
  local icon_hl = api.nvim_get_hl(0, { name = "RenderMarkdownLink", link = false })
  local h1_hl = api.nvim_get_hl(0, { name = "@markup.heading.1.markdown", link = false })
  local head_hl = api.nvim_get_hl(0, { name = "RenderMarkdownTableHead", link = false })
  local row_hl = api.nvim_get_hl(0, { name = "RenderMarkdownTableRow", link = false })
  local todo_hl = api.nvim_get_hl(0, { name = "RenderMarkdownTodo", link = false })
  local checked_hl = api.nvim_get_hl(0, { name = "@markup.list.checked", link = false })
  assert(not label_hl.underline, "Expected markdown link label without underline")
  assert(not url_hl.underline, "Expected raw markdown link URL without underline")
  assert(not icon_hl.underline, "Expected RenderMarkdownLink icon without underline")
  assert(h1_hl.bold == true, "Expected markdown H1 text bold")
  assert(row_hl.fg and head_hl.fg == row_hl.fg, "Expected matching table header and body borders")
  assert(todo_hl.fg ~= checked_hl.fg, "Expected todo and checked checkbox colors to differ")

  local lsp_opts = LazyVim.opts("nvim-lspconfig")
  local marksman = lsp_opts.servers and lsp_opts.servers.marksman
  assert(
    marksman
      and marksman.capabilities
      and marksman.capabilities.textDocument.semanticTokens == vim.NIL,
    "Expected marksman semantic tokens disabled"
  )

  local conform_opts = LazyVim.opts("conform.nvim")
  local md_fmt = conform_opts.formatters and conform_opts.formatters["markdownlint-cli2"]
  assert(
    md_fmt and md_fmt.prepend_args and md_fmt.prepend_args[1] == "--config",
    "Expected conform markdownlint-cli2 to pass --config"
  )

  local buf = api.nvim_create_buf(true, false)
  api.nvim_set_current_buf(buf)
  api.nvim_buf_set_lines(buf, 0, -1, false, {
    "- [BE] Довести ([ZP-12705](https://zeely.atlassian.net/browse/ZP-12705)) до мерджу",
    "- [-] Todo item",
    "> [!NOTE]",
  })
  vim.bo[buf].filetype = "markdown"
  vim.wait(400)

  assert(not Snacks.words.is_enabled({ buf = buf }), "Expected Snacks.words disabled on markdown")
  assert(Snacks.image.config.doc.inline == false, "Expected Snacks.image inline disabled")
  assert(Snacks.image.config.doc.float == true, "Expected Snacks.image float-on-hover enabled")
  assert(vim.wo.breakindent == true, "Expected breakindent enabled on markdown")
  assert(vim.wo.breakindentopt == "list:-1", "Expected list hanging breakindent on markdown")

  local ns = require("render-markdown.core.ui").ns
  assert(vim.wo.conceallevel == 3, "Expected conceallevel=3 in Normal mode")
  assert(vim.wo.concealcursor == "nc", "Expected concealcursor=nc in Normal mode")
  local marks = api.nvim_buf_get_extmarks(buf, ns, 0, -1, { details = true })
  assert(#marks > 0, "Expected render-markdown marks")

  local has_jira_inline_link = false
  for _, mark in ipairs(marks) do
    local virt = mark[4].virt_text
    if mark[4].virt_text_pos == "inline" and virt and virt[1] and virt[1][1] == "󰌃 " then
      has_jira_inline_link = true
      assert(
        mark[4].hl_mode == "replace",
        "Expected inline link icon to use hl_mode=replace via custom_handlers"
      )
    end
  end
  assert(has_jira_inline_link, "Expected Jira inline link icon extmark")

  local line1 = api.nvim_buf_get_lines(buf, 0, 1, false)[1]
  local be_col = line1:find("[BE]", 1, true) - 1
  local has_be_noconceal = false
  for _, cap in ipairs(vim.inspect_pos(buf, 0, be_col).treesitter) do
    if cap.capture == "noconceal" then
      has_be_noconceal = true
    end
  end
  assert(has_be_noconceal, "Expected @noconceal capture on bare [BE] bracket")

  local todo_bracket_col = api.nvim_buf_get_lines(buf, 1, 2, false)[1]:find("[-]", 1, true) - 1
  for _, cap in ipairs(vim.inspect_pos(buf, 1, todo_bracket_col).treesitter) do
    assert(cap.capture ~= "noconceal", "Expected [-] custom checkbox excluded from @noconceal")
  end

  api.nvim_feedkeys("v", "nx", false)
  vim.wait(200)
  assert(vim.wo.conceallevel == 0, "Expected conceallevel=0 in Visual mode")
  assert(
    #api.nvim_buf_get_extmarks(buf, ns, 0, -1, {}) == 0,
    "Expected render-markdown marks cleared in Visual mode"
  )
  api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  vim.wait(200)
  assert(vim.wo.conceallevel == 3, "Expected conceallevel=3 after leaving Visual mode")
  assert(
    #api.nvim_buf_get_extmarks(buf, ns, 0, -1, {}) > 0,
    "Expected render-markdown marks restored in Normal mode"
  )

  require("render-markdown").set(false)
  vim.wait(100)
  assert(vim.wo.conceallevel == 0, "Expected conceallevel=0 when render-markdown is toggled off")
  require("render-markdown").set(true)
  io.stdout:write("PASS markdown render modes, @noconceal, link handlers, and highlights\n")
end

local function run()
  require("lazy").load({
    plugins = {
      "nvim-treesitter",
      "nvim-treesitter-context",
      "nvim-treesitter-textobjects",
      "nvim-lint",
    },
  })
  check_queries()
  check_lint("sqlfluff", "SELECT FROM;", "SELECT 1;", "PRS")
  check_lint("markdownlint-cli2", "#Broken", "# Clean", "MD018")
  check_counter()
  check_native_013()
  check_markdown_ergonomics()
end

local ok, err = xpcall(run, debug.traceback)
if not ok then
  io.stderr:write(err .. "\n")
  vim.cmd("cquit 1")
end

vim.cmd("qa!")
