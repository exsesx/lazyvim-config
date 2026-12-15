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
end

local ok, err = xpcall(run, debug.traceback)
if not ok then
  io.stderr:write(err .. "\n")
  vim.cmd("cquit 1")
end

vim.cmd("qa!")
