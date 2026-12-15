return function(t)
  local jj = require("config.jj")
  local phase = require("phase")
  local statusline = require("config.statusline")

  t.test("Jujutsu bookmark transform is idempotent", function()
    local item = { text = "main\tabcd1234 initial commit" }
    assert(jj.transform_bookmark_item(item) ~= false, "First bookmark transform failed")
    t.equal(item.bookmark, "main")
    t.equal(item.info, "abcd1234 initial commit")
    assert(jj.transform_bookmark_item(item) ~= false, "Second bookmark transform dropped item")
    t.equal(item.bookmark, "main")
  end)

  t.test("Phase colorscheme loads Mocha and Latte palettes with ANSI terminal colors", function()
    phase.load("mocha")
    t.equal(vim.g.colors_name, "phase")
    assert(vim.api.nvim_get_hl(0, { name = "Normal" }).fg ~= nil)
    assert(vim.api.nvim_get_hl(0, { name = "Visual" }).bg ~= nil)
    assert(type(vim.g.terminal_color_0) == "string" and type(vim.g.terminal_color_15) == "string")

    local mocha_fg = vim.api.nvim_get_hl(0, { name = "Normal" }).fg
    phase.load("latte")
    local latte_fg = vim.api.nvim_get_hl(0, { name = "Normal" }).fg
    assert(latte_fg ~= nil and latte_fg ~= mocha_fg)
    assert(type(vim.g.terminal_color_0) == "string")

    phase.load("mocha")
    t.equal(vim.api.nvim_get_hl(0, { name = "Normal" }).fg, mocha_fg)
  end)

  t.test(
    "Native 0.13 statusline renders indicators and keeps filename visible at narrow widths",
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

      vim.api.nvim_buf_set_name(buf, t.temp .. "/lua/config/keymaps/multicursor.lua")
      vim.bo[buf].modified = true
      statusline.invalidate(buf)

      t.stub(jj, "label", function()
        return "󱗆 abcd* very-long-feature-bookmark-name,second-bookmark"
      end)

      local orig_cols = vim.o.columns
      for _, width in ipairs({ 50, 75, 80 }) do
        vim.o.columns = width
        local stl = statusline.render()
        local eval = vim.api.nvim_eval_statusline(stl, { maxwidth = width })
        assert(eval.str:find("N", 1, true), "Mode pill disappeared at " .. width)
        assert(
          eval.str:find("multicursor.lua", 1, true),
          "Filename disappeared at " .. width .. ": " .. eval.str
        )
        assert(eval.str:find("[+]", 1, true), "Modified flag disappeared at " .. width)
      end
      vim.o.columns = orig_cols
      vim.bo[buf].modified = false

      vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
      vim.wo.winpinned = false

      vim.bo[buf].filetype = "snacks_dashboard"
      t.equal(statusline.render(), "")
    end
  )
end
