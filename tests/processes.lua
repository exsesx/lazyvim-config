return function(t)
  local run = dofile("lua/plugins/snacks.lua").opts.scratch.win_by_ft.typescript.keys.source[2]
  local preview = dofile("lua/plugins/neo-tree.lua").opts.filesystem.window.mappings.L[1]

  local function process()
    local pending = {}
    t.stub(vim.fn, "executable", function()
      return 1
    end)
    t.stub(vim.fn, "system", function()
      error("Blocking process invocation")
    end)
    t.stub(vim, "system", function(command, opts, callback)
      pending[#pending + 1] = { command = command, opts = opts, finish = callback }
      if command[1] == "bun" then
        pending[#pending].contents = vim.fn.readfile(command[3])
      end

      return {}
    end)

    return pending
  end

  local function finish(job, result)
    local count = #t.notifications()
    local completed = false
    job.finish(result)
    t.equal(#t.notifications(), count)
    vim.schedule(function()
      completed = true
    end)
    assert(
      vim.wait(200, function()
        return completed
      end),
      "Process completion was not scheduled"
    )

    for i = count + 1, #t.notifications() do
      local notice = t.notifications()[i]
      if
        notice.opts and notice.opts.id == "typescript_scratch"
        or notice.message:find("Quick Look", 1, true)
      then
        return notice
      end
    end

    error("No workflow notification after process completion")
  end

  t.test("Scratch saves new and edited contents before starting Bun asynchronously", function()
    local pending = process()
    local path = t.temp .. "/scratch.ts"
    local buf = t.buffer({ "console.log('new')" })
    vim.api.nvim_buf_set_name(buf, path)
    run({ buf = buf })
    t.equal(pending[1].command, { "bun", "run", path })
    t.equal(pending[1].contents, { "console.log('new')" })
    t.equal(pending[1].opts.text, true)
    t.equal(#t.notifications(), 0)
    t.equal(vim.bo[buf].modified, false)

    local notice = finish(pending[1], { code = 0, stdout = "new\n", stderr = "" })
    t.equal(notice.message, "new")
    t.equal(notice.opts.id, "typescript_scratch")
    t.equal(notice.level, vim.log.levels.INFO)

    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "console.log('edited')" })
    run({ buf = buf })
    t.equal(pending[2].contents, { "console.log('edited')" })
    notice = finish(pending[2], { code = 0, stdout = "", stderr = "" })
    t.equal(notice.message, "Completed without output")
  end)

  t.test("Scratch reports failed saves, missing Bun, spawn errors, and process errors", function()
    local pending = process()
    local buf = t.buffer({ "unsaved" })
    run({ buf = buf })
    t.equal(#pending, 0)
    assert(t.notifications()[1].message:find("Could not save scratch", 1, true))

    vim.api.nvim_buf_set_name(buf, t.temp .. "/error.ts")
    t.stub(vim.fn, "executable", function()
      return 0
    end)
    run({ buf = buf })
    t.equal(#pending, 0)
    assert(t.notifications()[2].message:find("Bun is not available", 1, true))

    t.stub(vim.fn, "executable", function()
      return 1
    end)
    run({ buf = buf })
    local notice = finish(pending[1], { code = 1, stdout = "partial", stderr = "bad code" })
    t.equal(notice.level, vim.log.levels.ERROR)
    assert(notice.message:find("partial\nbad code", 1, true))
    assert(notice.message:find("code 1", 1, true))

    run({ buf = buf })
    notice = finish(pending[2], { code = 0, stdout = "", stderr = "warning" })
    t.equal(notice.level, vim.log.levels.WARN)
    t.equal(notice.message, "warning")

    t.stub(vim, "system", function()
      error("spawn failed")
    end)
    run({ buf = buf })
    assert(t.notifications()[#t.notifications()].message:find("Could not start Bun", 1, true))
  end)

  t.test("Quick Look returns before completion and reports failures", function()
    local pending = process()
    local state = {
      tree = {
        get_node = function()
          return { path = t.temp .. "/preview image.png" }
        end,
      },
    }
    preview(state)
    t.equal(pending[1].command, { "qlmanage", "-p", t.temp .. "/preview image.png" })
    t.equal(#t.notifications(), 0)
    local notice = finish(pending[1], { code = 2, stdout = "", stderr = "preview failed" })
    assert(notice.level == vim.log.levels.ERROR, vim.inspect(t.notifications()))
    assert(notice.message:find("preview failed", 1, true))

    local before_success = #t.notifications()
    preview(state)
    pending[2].finish({ code = 0, stdout = "preview closed", stderr = "" })
    vim.wait(20, function()
      return false
    end)
    for i = before_success + 1, #t.notifications() do
      assert(not t.notifications()[i].message:find("Quick Look", 1, true))
    end
    local count = #t.notifications()

    t.stub(vim, "system", function()
      error("spawn failed")
    end)
    preview(state)
    assert(t.notifications()[count + 1].message:find("Could not start Quick Look", 1, true))

    t.stub(vim.fn, "executable", function()
      return 0
    end)
    preview(state)
    assert(t.notifications()[count + 2].message:find("requires macOS", 1, true))
  end)
end
