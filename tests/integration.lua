-- Run in a fresh headless Neovim with the normal config after plugin updates.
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
    end)
    assert(done, name .. " did not report or clear " .. expected)
  end

  check(invalid, true)
  check(valid, false)
  io.stdout:write("PASS " .. name .. " unsaved edits\n")
end

local function check_counter()
  -- Headless startup skips the UI event that normally loads the terminal maps.
  api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
  require("lazy").load({ plugins = { "dial.nvim" } })
  local buf = api.nvim_create_buf(false, true)
  api.nvim_set_current_buf(buf)
  api.nvim_buf_set_lines(buf, 0, -1, false, { "a", "b", "c" })

  api.nvim_feedkeys(vim.keycode("<M-down><M-down>5g<C-a>"), "xt", false)
  local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
  assert(vim.deep_equal(lines, { "5a", "6b", "7c" }), "Counter produced " .. vim.inspect(lines))
  io.stdout:write("PASS native multicursor counter with Dial loaded\n")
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
end

local ok, err = xpcall(run, debug.traceback)
if not ok then
  io.stderr:write(err .. "\n")
  vim.cmd("cquit 1")
end

vim.cmd("qa!")
