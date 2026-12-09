return function(t)
  dofile("lua/config/autocmds/diffclipboard.lua")
  dofile("lua/config/keymaps/git.lua")

  local function comparison(source, expected)
    t.equal(#vim.api.nvim_tabpage_list_wins(0), 2)
    local sides = {}
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local buf = vim.api.nvim_win_get_buf(win)
      local name = vim.api.nvim_buf_get_name(buf)
      local side = name:find("Clipboard [", 1, true) and "clipboard" or "selection"
      sides[side] = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
      t.equal(vim.bo[buf].buftype, "nofile")
      t.equal(vim.bo[buf].bufhidden, "wipe")
      t.equal(vim.bo[buf].filetype, "lua")
      t.equal(vim.wo[win].diff, true)
      t.equal(vim.wo[win].wrap, false)
    end

    t.equal(sides, { clipboard = { "clip one", "clip two" }, selection = expected })
    t.equal(
      vim.api.nvim_buf_get_lines(source, 0, -1, false),
      { "one", "two", "three", "four", "five" }
    )
  end

  t.test("Clipboard diff distinguishes omitted, explicit one-line, and visual ranges", function()
    for _, scenario in ipairs({
      { "3G ghc", { "one", "two", "three", "four", "five" } },
      { "3G:3DiffClipboard<CR>", { "three" } },
      { ":2,4DiffClipboard<CR>", { "two", "three", "four" } },
      { "3GV ghc", { "three" } },
      { "4GVkk ghc", { "two", "three", "four" } },
    }) do
      local source = t.buffer()
      vim.bo.filetype = "lua"
      vim.fn.setreg("+", "clip one\r\nclip two\r\n")
      t.keys(scenario[1])
      comparison(source, scenario[2])
      t.keys("q")
      t.equal(#vim.api.nvim_list_tabpages(), 1)
    end
  end)

  t.test("Two clipboard comparisons coexist with unique buffer names", function()
    local source = t.buffer()
    vim.bo.filetype = "lua"
    vim.fn.setreg("+", "clip one\nclip two")
    local original_tab = vim.api.nvim_get_current_tabpage()
    local initial_tabs = #vim.api.nvim_list_tabpages()
    t.keys(":1DiffClipboard<CR>")
    comparison(source, { "one" })
    local first_tab = vim.api.nvim_get_current_tabpage()

    vim.api.nvim_set_current_tabpage(original_tab)
    t.keys(":2DiffClipboard<CR>")
    comparison(source, { "two" })
    t.equal(#vim.api.nvim_list_tabpages(), initial_tabs + 2)
    vim.api.nvim_set_current_tabpage(first_tab)
    comparison(source, { "one" })
  end)
end
