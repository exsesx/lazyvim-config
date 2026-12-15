return function(t)
  local function clear_maps()
    vim.cmd("mapclear")
    t.buffer()
  end

  local function load_keymaps()
    clear_maps()
    for name in pairs(package.loaded) do
      if name:match("^config%.keymaps") then
        package.loaded[name] = nil
      end
    end

    vim.keymap.set("n", "<leader>l", "<Nop>")
    require("config.keymaps")
  end

  local function select_leader_maps()
    local found = {}
    for _, mapping in ipairs(vim.api.nvim_get_keymap("s")) do
      if mapping.lhs:sub(1, 1) == " " then
        found[#found + 1] = mapping.lhs
      end
    end

    return found
  end

  t.test("Keymaps avoid select-mode leader collisions and preserve cursor on J", function()
    t.stub(_G, "LazyVim", {
      has = function()
        return false
      end,
    })
    load_keymaps()
    t.equal(select_leader_maps(), {})

    t.buffer({ "alpha", "beta", "gamma", "delta" })
    vim.api.nvim_win_set_cursor(0, { 1, 2 })
    local last_cmd = vim.fn.histget(":", -1)
    t.keys("3J")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "alpha beta gamma", "delta" })
    t.equal(vim.api.nvim_win_get_cursor(0), { 1, 2 })
    t.equal(vim.fn.histget(":", -1), last_cmd)
  end)

  t.test("Visual <leader>p keeps the register; n/N follow the search direction", function()
    t.stub(_G, "LazyVim", {
      has = function()
        return false
      end,
    })
    load_keymaps()

    t.buffer({ "foo bar" })
    vim.fn.setreg('"', "X", "v")
    t.keys("$viw p")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "foo X" })
    t.equal(vim.fn.getreg('"'), "X")

    t.buffer({ "foo bar baz" })
    t.keys("wviw p")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "foo X baz" })
    t.equal(vim.fn.getreg('"'), "X")

    t.buffer({ "a x", "b x", "c x" })
    vim.api.nvim_win_set_cursor(0, { 2, 0 })
    t.keys("?x<CR>")
    t.equal(vim.fn.line("."), 1)
    t.keys("n")
    t.equal(vim.fn.line("."), 2)
    t.keys("N")
    t.equal(vim.fn.line("."), 1)
  end)

  t.test("Native 0.13 multicursor helpers add, skip, edit, clear, and restore cursors", function()
    clear_maps()
    local snippet_stops = 0
    t.stub(_G, "LazyVim", {
      cmp = {
        actions = {
          snippet_stop = function()
            snippet_stops = snippet_stops + 1
          end,
        },
      },
    })
    dofile("lua/config/keymaps/multicursor.lua")

    local ns = vim.api.nvim_create_namespace("nvim.multicursor")
    local function mark_count()
      return #vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {})
    end

    t.buffer({ "alpha", "beta", "gamma" })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    t.keys("<M-down><M-down>")
    t.equal(mark_count(), 2)
    t.keys("I> <Esc>")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "> alpha", "> beta", "> gamma" })

    vim.o.follow = true
    t.keys("<Esc>")
    t.equal(mark_count(), 0)
    t.equal(vim.o.follow, false)
    t.equal(snippet_stops, 0)

    t.keys("gQ")
    t.equal(mark_count(), 2)
    t.keys("<Esc><Esc>")
    t.equal(mark_count(), 0)
    t.equal(snippet_stops, 1)

    t.buffer({ "  value = 1", "  value = 2" })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    t.keys("<C-n>iX<Esc>")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "X  value = 1", "  value = 2" })

    t.buffer({ "foo one", "foo two", "foo three", "foo four" })
    vim.api.nvim_win_set_cursor(0, { 1, 1 })
    t.keys("<C-n><C-x>")
    t.equal(mark_count(), 1)
    t.equal(vim.api.nvim_win_get_cursor(0), { 3, 0 })
    t.keys("ciwbar<Esc>")
    t.equal(
      vim.api.nvim_buf_get_lines(0, 0, -1, false),
      { "bar one", "foo two", "bar three", "foo four" }
    )
    t.keys("<Esc>")

    t.buffer({ "hit a", "miss", "hit b", "hit c" })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    t.keys("g<C-n>")
    t.equal(mark_count(), 2)
    t.keys("ciwOK<Esc>")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "OK a", "miss", "OK b", "OK c" })
    t.keys("<Esc>")

    vim.o.ignorecase = true
    vim.o.smartcase = true
    t.buffer({ "Foo", "FOO", "foo", "Foo" })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    t.keys("g<C-n>ciwBar<Esc>")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "Bar", "FOO", "foo", "Bar" })
    t.keys("<Esc>")
    vim.keymap.del("n", "<Esc>")
  end)

  t.test("0.13 window pin and buffer-local directory shortcuts work cleanly", function()
    clear_maps()
    dofile("lua/config/keymaps/other.lua")

    t.equal(vim.wo.winpinned, false)
    t.keys(" wp")
    t.equal(vim.wo.winpinned, true)
    t.keys(" wp")
    t.equal(vim.wo.winpinned, false)

    local dir = t.temp .. "/bcd-test"
    vim.fn.mkdir(dir, "p")
    local file = dir .. "/sample.txt"
    vim.fn.writefile({ "hello" }, file)
    vim.cmd.edit(vim.fn.fnameescape(file))

    local buf = vim.api.nvim_get_current_buf()
    t.equal(vim.fn.haslocaldir(-1, 0), 0)
    t.keys(" bc")
    t.equal(vim.fn.getcwd(-1, -1, buf), dir)
    t.keys(" bC")
    t.equal(vim.fn.haslocaldir(-1, 0), 0)
  end)

  t.test("Undo shortcut loads and opens Neovim's bundled undotree", function()
    clear_maps()
    t.equal(vim.fn.exists(":Undotree"), 0)
    dofile("lua/config/keymaps/undotree.lua")
    t.keys(" uu")
    t.equal(vim.fn.exists(":Undotree"), 2)
    local found = false
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "nvim-undotree" then
        found = true
      end
    end

    assert(found, "Bundled undo window was not opened")
  end)
end
