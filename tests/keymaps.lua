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
    vim.keymap.set("v", "<leader>de", "<Nop>")
    require("config.keymaps")
  end

  t.test("Terminal loading installs shared and terminal mappings only", function()
    t.stub(_G, "LazyVim", {
      has = function()
        return false
      end,
    })
    load_host(false)
    t.equal(vim.fn.maparg("<leader>ll", "n"), ":Lazy<CR>")
    t.equal(vim.fn.maparg("<leader>lf", "n"), " cf")
    t.equal(vim.fn.maparg("<leader>lf", "v"), " cf")
    assert(vim.fn.maparg("<leader>xa", "n", false, true).callback)
    assert(vim.fn.maparg("<leader>uu", "n", false, true).callback)
    t.equal(vim.fn.maparg("<leader>ghc", "n"), ":DiffClipboard<CR>")
    t.equal(package.loaded["config.keymaps.vscode"], nil)
    t.equal(vim.fn.maparg("<leader>gn", "n"), "")
    t.equal(vim.fn.maparg("-", "n"), "")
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

  t.test("Multicursor owns its mappings after setup and after LazyVim defaults", function()
    for _, already_loaded in ipairs({ false, true }) do
      clear_maps()
      local enabled, cursors = false, false
      local calls = {}
      local setup = false
      local mc = setmetatable({}, {
        __index = function(_, name)
          return function(value)
            assert(setup, "Mapping invoked before multicursor setup")
            calls[#calls + 1] = { name, value }
          end
        end,
      })
      mc.setup = function()
        setup = true
      end
      mc.cursorsEnabled = function()
        return enabled
      end
      mc.hasCursors = function()
        return cursors
      end
      t.stub(package.loaded, "multicursor-nvim", mc)
      t.stub(package.loaded, "config.keymaps", already_loaded and true or nil)
      t.stub(_G, "LazyVim", {
        cmp = {
          actions = {
            snippet_stop = function()
              calls[#calls + 1] = { "snippet_stop" }
            end,
          },
        },
      })
      local spec = dofile("lua/plugins/multicursor.lua")[1]
      t.equal(spec.event, "VeryLazy")
      spec.config()

      if not already_loaded then
        vim.keymap.set("n", "<Esc>", "<Nop>", { desc = "Default Escape" })
        vim.api.nvim_exec_autocmds("User", { pattern = "LazyVimKeymaps" })
      end

      t.keys("<M-up><M-down><C-n><C-x><C-p> mn mp")
      t.equal(calls, {
        { "lineAddCursor", -1 },
        { "lineAddCursor", 1 },
        { "matchAddCursor", 1 },
        { "matchSkipCursor", 1 },
        { "matchAddCursor", -1 },
        { "nextCursor" },
        { "prevCursor" },
      })
      t.equal(vim.fn.maparg("<leader>mn", "n", false, true).desc, "Next Cursor")
      t.equal(vim.fn.maparg("<leader>mp", "n", false, true).desc, "Previous Cursor")

      t.keys("<Esc>")
      t.equal(calls[#calls], { "enableCursors" })
      enabled, cursors = true, true
      t.keys("<Esc>")
      t.equal(calls[#calls], { "clearCursors" })
      cursors = false
      t.keys("<Esc>")
      t.equal(calls[#calls], { "snippet_stop" })
      t.equal(vim.fn.mode(), "n")
      vim.keymap.del("n", "<Esc>")
    end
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
