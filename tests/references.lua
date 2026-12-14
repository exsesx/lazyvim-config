return function(t)
  dofile("lua/config/keymaps/copy-utils.lua")
  local path = t.temp .. "/file with spaces | # %.lua"
  vim.fn.writefile({ "one", "two", "three", "four", "five" }, path)

  t.test("Unnamed buffers preserve the clipboard when copying references", function()
    t.buffer()
    vim.fn.setreg("+", "keep this")

    t.keys(" xa")
    t.keys("Vj xy<Esc>")

    t.equal(vim.fn.getreg("+"), "keep this")
    t.equal(#t.notifications(), 2)
  end)

  t.test("File references round-trip absolute and relative normal/visual mappings", function()
    local cwd = vim.fn.getcwd()
    vim.cmd.cd(vim.fn.fnameescape(t.temp))

    for _, mapping in ipairs({ "xa", "xy" }) do
      for _, selection in ipairs({
        { "3G", ":3", 3 },
        { "2GVjj", ":2-4", 2 },
        { "4GVkk", ":2-4", 2 },
      }) do
        vim.cmd.edit(vim.fn.fnameescape(path))
        t.keys(selection[1] .. " " .. mapping)
        local expected = mapping == "xa" and path or vim.fn.fnamemodify(path, ":t")
        t.equal(vim.fn.getreg("+"), expected .. selection[2])

        t.buffer()
        t.keys(" xo")
        t.equal(vim.api.nvim_buf_get_name(0), path)
        t.equal(vim.fn.line("."), selection[3])
      end
    end

    vim.cmd.cd(vim.fn.fnameescape(cwd))
  end)

  t.test(
    "File reference opener accepts plain paths and line suffixes, clamps stale lines",
    function()
      for _, suffix in ipairs({
        { "", nil },
        { ":2", 2 },
        { ":2-4", 2 },
        { ":L3", 3 },
        { ":L3-4", 3 },
        { ":0", 1 },
        { ":9000", 5 },
      }) do
        t.buffer()
        vim.fn.setreg("+", path .. suffix[1])
        t.keys(" xo")
        t.equal(vim.api.nvim_buf_get_name(0), path)
        if suffix[2] then
          t.equal(vim.fn.line("."), suffix[2])
        end
      end

      local literal = path .. ":12"
      vim.fn.writefile({ "literal colon filename" }, literal)
      vim.fn.setreg("+", literal)
      t.keys(" xo")
      t.equal(vim.api.nvim_buf_get_name(0), literal)

      -- Supports trimmed whitespace, path:line:col, and file:// URIs with #L fragments.
      t.buffer()
      vim.fn.setreg("+", "  " .. path .. ":3:4\n")
      t.keys(" xo")
      t.equal(vim.api.nvim_buf_get_name(0), path)
      t.equal(vim.api.nvim_win_get_cursor(0), { 3, 3 })

      local uri = vim.uri.from_fname(path)
      t.buffer()
      vim.fn.setreg("+", uri .. "#L4-L5")
      t.keys(" xo")
      t.equal(vim.api.nvim_buf_get_name(0), path)
      t.equal(vim.fn.line("."), 4)
    end
  )

  t.test("Invalid file references notify without changing the current buffer", function()
    local buf = t.buffer()
    for _, input in ipairs({ "", t.temp .. "/missing:5", path .. ":12-", path .. ":Lx" }) do
      local count = #t.notifications()
      vim.fn.setreg("+", input)
      t.keys(" xo")
      t.equal(vim.api.nvim_get_current_buf(), buf)
      t.equal(#t.notifications(), count + 1)
      t.equal(t.notifications()[count + 1].level, vim.log.levels.ERROR)
    end
  end)
end
