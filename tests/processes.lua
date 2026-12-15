return function(t)
  local snacks_spec = dofile("lua/plugins/snacks.lua")
  local run = snacks_spec.opts.scratch.win_by_ft.typescript.keys.source[2]
  local explorer = snacks_spec.opts.picker.sources.explorer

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
      if notice.opts and notice.opts.id == "typescript_scratch" then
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

  t.test("Snacks explorer actions guard deletion, trash fallback, and visual open", function()
    local mock_tree = {
      refresh = function() end,
    }
    local mock_actions = {
      update = function() end,
    }

    t.stub(package.loaded, "snacks.explorer.tree", mock_tree)
    t.stub(package.loaded, "snacks.explorer.actions", mock_actions)

    local buf_a = t.temp .. "/a.txt"
    local buf_b = t.temp .. "/b.txt"
    vim.fn.writefile({ "a" }, buf_a)
    vim.fn.writefile({ "b" }, buf_b)

    local main_win = vim.api.nvim_get_current_win()
    local items = {}
    local closed = 0
    local picker = {
      main = main_win,
      opts = {},
      close = function()
        closed = closed + 1
      end,
      cwd = function()
        return t.temp
      end,
      selected = function()
        return { { file = buf_a } }
      end,
      list = {
        row2idx = function(_, row)
          return row
        end,
        get = function(_, idx)
          return items[idx]
        end,
        set_selected = function() end,
      },
    }

    items = {
      { file = buf_a, dir = false },
      { file = buf_b, dir = false },
    }
    t.buffer({ "a.txt", "b.txt" })
    t.keys("1GVj")
    explorer.actions.explorer_confirm(picker)
    t.equal(vim.api.nvim_buf_get_name(0), buf_b)
    assert(vim.fn.bufloaded(buf_a) == 1)
    t.equal(closed, 0)

    picker.opts.jump = { close = true }
    t.buffer({ "a.txt", "b.txt" })
    t.keys("1GVj")
    explorer.actions.explorer_confirm(picker)
    t.equal(closed, 1)
    picker.opts.jump = nil

    local deleted_bufs = {}
    local errors = {}
    t.stub(_G, "Snacks", {
      picker = {
        util = {
          path = function(it)
            return it.file
          end,
          confirm = function(_, cb)
            cb()
          end,
        },
      },
      bufdelete = function(opts)
        deleted_bufs[#deleted_bufs + 1] = opts.file
      end,
      notify = {
        error = function(msg)
          errors[#errors + 1] = msg
        end,
      },
    })
    explorer.actions.explorer_delete(picker)
    t.equal(vim.fn.filereadable(buf_a), 0)
    t.equal(deleted_bufs, { buf_a })

    local confirms = 0
    Snacks.picker.util.confirm = function(_, cb)
      confirms = confirms + 1
      cb()
    end
    items = {
      { file = t.temp, dir = true },
    }
    t.buffer({ "root" })
    t.keys("1GV")
    explorer.actions.explorer_delete(picker)
    t.equal(confirms, 0)
    t.equal(vim.fn.isdirectory(t.temp), 1)

    local buf_c = t.temp .. "/c.txt"
    vim.fn.writefile({ "c" }, buf_c)
    local dirty_buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(dirty_buf, buf_c)
    vim.api.nvim_buf_set_lines(dirty_buf, 0, -1, false, { "unsaved edit" })
    vim.bo[dirty_buf].modified = true
    items = {
      { file = buf_c, dir = false },
    }
    t.buffer({ "c.txt" })
    t.keys("1GV")
    explorer.actions.explorer_trash(picker)
    t.equal(vim.fn.filereadable(buf_c), 1)
    vim.api.nvim_buf_delete(dirty_buf, { force = true })

    t.stub(vim.fn, "executable", function()
      return 0
    end)
    items = {
      { file = buf_b, dir = false },
    }
    t.buffer({ "b.txt" })
    t.keys("1GV")
    explorer.actions.explorer_trash(picker)
    t.equal(vim.fn.filereadable(buf_b), 1)
    assert(#errors > 0, "Missing trash executable must refuse rather than delete permanently")
  end)
end
