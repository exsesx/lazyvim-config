return function(t)
  local jj = require("config.jj")
  local phase = require("phase")
  local statusline = require("config.statusline")

  t.test("Jujutsu summary parser normalizes statuses, renames, and conflicts", function()
    local summary = table.concat({
      "M lua/config/options.lua",
      "A lua/phase/init.lua",
      "D lua/plugins/neo-tree.lua",
      "R lua/{old => new}/mod.lua",
      "R legacy.lua => modern.lua",
      "C a.lua => b.lua",
    }, "\n")
    local conflicts = table.concat({
      "lua/config/options.lua    2-sided conflict",
      "dir/a b.lua    2-sided conflict",
    }, "\n")

    local parsed = jj.parse_summary(summary, "/repo", conflicts)
    t.equal(parsed, {
      { status = "UU", file = "/repo/lua/config/options.lua" },
      { status = "UU", file = "/repo/dir/a b.lua" },
      { status = " A", file = "/repo/lua/phase/init.lua" },
      { status = " D", file = "/repo/lua/plugins/neo-tree.lua" },
      { status = " R", file = "/repo/lua/new/mod.lua" },
      { status = " R", file = "/repo/modern.lua" },
      { status = " A", file = "/repo/b.lua" },
    })

    local item = { text = "main\tabcd1234 initial commit" }
    local first = jj.transform_bookmark_item(item)
    assert(first ~= false, "First bookmark transform failed")
    t.equal(item.bookmark, "main")
    t.equal(item.info, "abcd1234 initial commit")
    local second = jj.transform_bookmark_item(item)
    assert(second ~= false, "Second bookmark transform dropped item")
    t.equal(item.bookmark, "main")
  end)

  t.test("Phase colorscheme loads Mocha and Latte palettes matching Rex colors", function()
    phase.load("mocha")
    t.equal(vim.g.colors_name, "phase")
    t.equal(vim.api.nvim_get_hl(0, { name = "Normal" }).fg, 0xE0E6EC)
    t.equal(vim.api.nvim_get_hl(0, { name = "Visual" }).bg, 0x3A3D43)
    t.equal(vim.api.nvim_get_hl(0, { name = "SnacksPickerListCursorLine" }).bg, 0x3A3D43)
    t.equal(vim.api.nvim_get_hl(0, { name = "PhaseStlModeNormal" }).bold, true)
    t.equal(vim.api.nvim_get_hl(0, { name = "PhaseStlModePillNormal" }).bg, 0x3A3D43)
    t.equal(vim.api.nvim_get_hl(0, { name = "PhaseStlModePillNormal" }).fg, 0x89B4FA)
    t.equal(vim.api.nvim_get_hl(0, { name = "NeogitGraphWhite" }).fg, 0xE0E6EC)
    t.equal(vim.api.nvim_get_hl(0, { name = "BlinkCmpMenuSelection" }).bg, 0x3A3D43)

    phase.load("latte")
    t.equal(vim.api.nvim_get_hl(0, { name = "Normal" }).fg, 0x252A32)
    t.equal(vim.api.nvim_get_hl(0, { name = "Visual" }).bg, 0xADB8C6)
    t.equal(vim.api.nvim_get_hl(0, { name = "CursorLine" }).bg, 0xD9DEE5)
    t.equal(vim.api.nvim_get_hl(0, { name = "PhaseStlModePillNormal" }).bg, 0xBEC4CC)
    t.equal(vim.api.nvim_get_hl(0, { name = "PhaseStlModePillNormal" }).fg, 0x252A32)
    t.equal(vim.api.nvim_get_hl(0, { name = "NeogitGraphWhite" }).fg, 0x252A32)
    t.equal(vim.api.nvim_get_hl(0, { name = "LspReferenceText" }).bg, 0xD9DEE5)
  end)

  t.test(
    "Native 0.13 statusline renders mode, multicursor, pin, recording, and hides on dashboard",
    function()
      local buf = t.buffer({ "alpha", "beta" })
      statusline.invalidate(buf)

      local ns = vim.api.nvim_create_namespace("nvim.multicursor")
      vim.api.nvim_buf_set_extmark(buf, ns, 0, 0, {})
      vim.wo.winpinned = true
      t.stub(vim.fn, "reg_recording", function()
        return "q"
      end)

      local rendered = statusline.render()
      assert(rendered:find("PhaseStlModeNormal", 1, true), "Missing mode pill")
      assert(rendered:find("● @q", 1, true), "Missing macro recording indicator")
      assert(rendered:find("MC 2", 1, true), "Missing multicursor count")
      assert(rendered:find("󰐃", 1, true), "Missing pinned window badge")

      vim.api.nvim_buf_set_name(
        buf,
        "/Users/exsesx/.config/nvim/lua/config/keymaps/multicursor.lua"
      )
      statusline.invalidate(buf)
      local narrow = statusline.render()
      assert(narrow:find("%<", 1, true), "Statusline must place %< truncation marker before path")
      local eval50 = vim.api.nvim_eval_statusline(narrow, { maxwidth = 50 })
      assert(eval50.str:find("N", 1, true), "Mode pill disappeared at 50 columns: " .. eval50.str)

      vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
      vim.wo.winpinned = false

      vim.bo[buf].filetype = "snacks_dashboard"
      t.equal(statusline.render(), "")
    end
  )
end
