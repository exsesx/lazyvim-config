return function(t)
  local function clear_maps()
    vim.cmd("mapclear")
    t.buffer()
  end

  local function load_host(vscode)
    clear_maps()
    vim.g.vscode = vscode
    for name in pairs(package.loaded) do
      if name:match("^config%.keymaps") then
        package.loaded[name] = nil
      end
    end

    -- Defaults removed or replaced by the user configuration.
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

  t.test("Terminal loading installs shared and terminal mappings only", function()
    t.stub(_G, "LazyVim", {
      has = function()
        return false
      end,
    })
    load_host(false)
    t.equal(vim.fn.maparg("<leader>ll", "n"), "<Cmd>Lazy<CR>")
    t.equal(vim.fn.maparg("<leader>le", "n"), "<Cmd>LazyExtras<CR>")
    t.equal(vim.fn.maparg("<leader>lf", "n"), " cf")
    t.equal(vim.fn.maparg("<leader>lf", "v"), " cf")
    assert(vim.fn.maparg("<leader>xa", "n", false, true).callback)
    assert(vim.fn.maparg("<leader>uu", "n", false, true).callback)
    t.equal(vim.fn.maparg("<leader>ghc", "n"), ":DiffClipboard<CR>")
    t.equal(vim.fn.maparg("Q", "n"), "")
    t.equal(vim.fn.maparg("<leader>mt", "n"), "Q")
    t.equal(vim.fn.maparg("<leader>qr", "n"), "<Cmd>restart<CR>")
    assert(vim.fn.maparg("<leader>wp", "n", false, true).callback)
    assert(vim.fn.maparg("<leader>bc", "n", false, true).callback)
    t.equal(package.loaded["config.keymaps.vscode"], nil)
    t.equal(vim.fn.maparg("<leader>gn", "n"), "")
    t.equal(vim.fn.maparg("-", "n"), "")
    t.equal(select_leader_maps(), {})
  end)

  t.test("Visual <leader>p keeps the register; n/N follow the search direction", function()
    t.stub(_G, "LazyVim", {
      has = function()
        return false
      end,
    })
    load_host(false)

    -- Replacing a selection that ends the line must not shift the paste left.
    t.buffer({ "foo bar" })
    vim.fn.setreg('"', "X", "v")
    t.keys("$viw p")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "foo X" })
    t.equal(vim.fn.getreg('"'), "X")

    t.buffer({ "foo bar baz" })
    t.keys("wviw p")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "foo X baz" })
    t.equal(vim.fn.getreg('"'), "X")

    -- After a backward search, n still moves down and N up.
    t.buffer({ "a x", "b x", "c x" })
    vim.api.nvim_win_set_cursor(0, { 2, 0 })
    t.keys("?x<CR>")
    t.equal(vim.fn.line("."), 1)
    t.keys("n")
    t.equal(vim.fn.line("."), 2)
    t.keys("N")
    t.equal(vim.fn.line("."), 1)
  end)

  t.test("VS Code routes document/selection formatting, rename, and hover natively", function()
    local actions = {}
    local scripts = {}
    t.stub(package.loaded, "vscode", {
      action = function(name)
        actions[#actions + 1] = { name, vim.fn.mode(), vim.fn.line("v"), vim.fn.line(".") }
      end,
      eval_async = function(code, opts)
        scripts[#scripts + 1] = { code = code, args = opts and opts.args }
      end,
    })
    load_host(true)
    t.equal(vim.fn.maparg("<leader>uu", "n"), "")
    t.equal(package.loaded["config.keymaps.other"], nil)
    t.equal(package.loaded["config.keymaps.copy-utils"], nil)

    -- Shared text-editing shortcuts also load in VS Code.
    t.equal(vim.fn.maparg("gh", "n"), "^")
    t.equal(vim.fn.maparg("<leader>d", "x"), '"_d')

    -- J preserves cursor position and supports counts without touching command history.
    t.buffer({ "alpha", "beta", "gamma", "delta" })
    vim.api.nvim_win_set_cursor(0, { 1, 2 })
    local last_cmd = vim.fn.histget(":", -1)
    t.keys("3J")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "alpha beta gamma", "delta" })
    t.equal(vim.api.nvim_win_get_cursor(0), { 1, 2 })
    t.equal(vim.fn.histget(":", -1), last_cmd)
    t.buffer()

    t.keys(" ghc")
    t.equal(actions[#actions][1], "workbench.files.action.compareWithClipboard")
    t.keys(" 3")
    t.equal(actions[#actions][1], "workbench.action.openEditorAtIndex3")

    t.keys("2G xy")
    t.equal(scripts[#scripts].args, { absolute = false, location = "2" })
    t.keys("2GVj xa")
    t.equal(scripts[#scripts].args, { absolute = true, location = "2-3" })
    t.equal(vim.fn.mode(), "n")
    scripts = {}

    for _, key in ipairs({ "lf", "cf" }) do
      t.keys("2G " .. key)
      t.equal(actions[#actions][1], "editor.action.formatDocument")
      t.keys("2GVj " .. key)
      t.equal(actions[#actions], { "editor.action.formatSelection", "V", 2, 3 })
      t.equal(vim.fn.mode(), "V")
      t.keys("<Esc>")
    end

    for _, key in ipairs({ "lr", "cr" }) do
      t.keys(" " .. key)
      t.equal(actions[#actions][1], "editor.action.rename")
    end

    for _, key in ipairs({ "ld", "cd" }) do
      t.keys(" " .. key)
      t.equal(actions[#actions][1], "editor.action.showHover")
    end

    t.keys(" lR cR")
    t.equal(#scripts, 2)
    t.equal(select_leader_maps(), {})
    vim.g.vscode = false
  end)

  t.test("Oil and Neogit specs own their existing command shortcuts", function()
    clear_maps()
    local opened = {}
    for _, command in ipairs({ "Oil", "Neogit" }) do
      vim.api.nvim_create_user_command(command, function(opts)
        opened[#opened + 1] = { command, opts.args }
      end, { nargs = "*" })
    end

    for _, spec in ipairs({ dofile("lua/plugins/oil.lua")[1], dofile("lua/plugins/neogit.lua") }) do
      for _, mapping in ipairs(spec.keys) do
        vim.keymap.set(mapping.mode or "n", mapping[1], mapping[2], { desc = mapping.desc })
      end
    end

    t.keys(" fo- gn")
    t.equal(opened, { { "Oil", "" }, { "Oil", "" }, { "Neogit", "kind=tab" } })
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

    -- Add cursors vertically with <M-down>/<M-up> and edit simultaneously.
    t.buffer({ "alpha", "beta", "gamma" })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    t.keys("<M-down><M-down>")
    t.equal(mark_count(), 2)
    t.keys("I> <Esc>")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "> alpha", "> beta", "> gamma" })

    -- <Esc> clears active cursors and resets follow mode without invoking snippet_stop.
    vim.o.follow = true
    t.keys("<Esc>")
    t.equal(mark_count(), 0)
    t.equal(vim.o.follow, false)
    t.equal(snippet_stops, 0)

    -- gQ restores cleared native multicursors, then a second <Esc> hits the fallback.
    t.keys("gQ")
    t.equal(mark_count(), 2)
    t.keys("<Esc><Esc>")
    t.equal(mark_count(), 0)
    t.equal(snippet_stops, 1)

    -- Looking ahead from indentation must not add cursors on the same line.
    t.buffer({ "  value = 1", "  value = 2" })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    t.keys("<C-n>iX<Esc>")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "X  value = 1", "  value = 2" })

    -- <C-n> adds matching word cursors and <C-x> skips the current match.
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

    -- g<C-n> places cursors on every match in the buffer.
    t.buffer({ "hit a", "miss", "hit b", "hit c" })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    t.keys("g<C-n>")
    t.equal(mark_count(), 2)
    t.keys("ciwOK<Esc>")
    t.equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "OK a", "miss", "OK b", "OK c" })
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
