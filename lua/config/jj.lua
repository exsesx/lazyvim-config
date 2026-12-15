local M = {}

local uv = vim.uv
local jj_template =
  'change_id.shortest(4) ++ if(empty, "", "*") ++ if(bookmarks, " " ++ bookmarks.join(","))'

local label_cache = {}
local label_inflight = {}
local label_pending = {}
local snapshot_inflight = {}
local snapshot_pending = {}
local snapshot_timers = {}
local watchers = {}
local debounce_timers = {}

---@param target? integer|string
---@return string?
function M.root(target)
  if type(target) == "string" then
    return vim.fs.root(target, ".jj")
  end

  local buf = target or 0
  local cached = vim.b[buf].jj_root
  if cached ~= nil then
    return cached or nil
  end

  local found = vim.fs.root(buf, ".jj")
  vim.b[buf].jj_root = found or false

  return found
end

---@param root string
function M.refresh_label(root)
  if not root or vim.fn.executable("jj") ~= 1 then
    return
  end

  if label_inflight[root] then
    label_pending[root] = true

    return
  end

  label_inflight[root] = true
  label_pending[root] = nil
  vim.system(
    { "jj", "--ignore-working-copy", "log", "-r", "@", "--no-graph", "-T", jj_template },
    { cwd = root, text = true },
    vim.schedule_wrap(function(result)
      label_inflight[root] = nil
      local label = ""
      if result.code == 0 then
        local out = vim.trim(result.stdout or "")
        if out ~= "" then
          label = "󱗆 " .. out
        end
      end

      if label_cache[root] ~= label then
        label_cache[root] = label
        vim.cmd.redrawstatus()
      end

      if label_pending[root] then
        label_pending[root] = nil
        M.refresh_label(root)
      end
    end)
  )
end

---@param root string
local function schedule_root_refresh(root)
  local timer = debounce_timers[root]
  if not timer then
    timer = assert(uv.new_timer())
    debounce_timers[root] = timer
  end

  timer:start(
    100,
    0,
    vim.schedule_wrap(function()
      M.refresh_label(root)

      if explorer_state[root] then
        explorer_state[root].last = 0
      end

      if package.loaded["snacks.explorer.watch"] then
        require("snacks.explorer.watch").refresh()
      end
    end)
  )
end

---@param root string
---@return string
local function resolve_jj_repo_dir(root)
  local repo_path = root .. "/.jj/repo"
  local stat = uv.fs_stat(repo_path)
  if stat and stat.type == "file" then
    local ok, lines = pcall(vim.fn.readfile, repo_path)
    if ok and lines[1] then
      local target = vim.trim(lines[1])
      if target ~= "" then
        if target:sub(1, 1) ~= "/" then
          target = vim.fs.normalize(root .. "/.jj/" .. target)
        end

        return target
      end
    end
  end

  return repo_path
end

---@param root string
function M.watch_root(root)
  if not root or watchers[root] then
    return
  end

  local repo_dir = resolve_jj_repo_dir(root)
  local watch_paths = {
    repo_dir .. "/op_heads/heads",
    root .. "/.jj/working_copy",
  }

  local handles = {}
  for _, path in ipairs(watch_paths) do
    if uv.fs_stat(path) then
      local handle = uv.new_fs_event()
      if handle then
        local ok = handle:start(path, {}, function()
          schedule_root_refresh(root)
        end)
        if ok then
          handles[#handles + 1] = handle
        elseif not handle:is_closing() then
          handle:close()
        end
      end
    end
  end

  watchers[root] = handles
end

---@param root string
local function run_snapshot(root)
  if snapshot_inflight[root] then
    snapshot_pending[root] = true

    return
  end

  snapshot_inflight[root] = true
  snapshot_pending[root] = nil
  vim.system(
    { "jj", "util", "snapshot" },
    { cwd = root, text = true },
    vim.schedule_wrap(function(res)
      snapshot_inflight[root] = nil
      if res.code ~= 0 then
        local err = vim.trim((res.stderr or "") .. "\n" .. (res.stdout or ""))
        vim.notify("jj snapshot failed" .. (err ~= "" and (": " .. err) or ""), vim.log.levels.WARN)
      end

      M.refresh_label(root)
      if snapshot_pending[root] then
        snapshot_pending[root] = nil
        run_snapshot(root)
      end
    end)
  )
end

---@param root string
local function schedule_snapshot(root)
  if not root or vim.g.lite_mode or vim.fn.executable("jj") ~= 1 then
    return
  end

  local timer = snapshot_timers[root]
  if not timer then
    timer = assert(uv.new_timer())
    snapshot_timers[root] = timer
  end

  timer:start(
    250,
    0,
    vim.schedule_wrap(function()
      run_snapshot(root)
    end)
  )
end

---@return string
function M.label()
  if vim.g.lite_mode then
    return ""
  end

  local root = M.root(0)
  if not root then
    return ""
  end

  if label_cache[root] == nil then
    M.watch_root(root)
    M.refresh_label(root)

    return ""
  end

  return label_cache[root]
end

function M.setup_autocmds()
  if M._autocmds_ready or vim.g.lite_mode then
    return
  end

  M._autocmds_ready = true
  local group = vim.api.nvim_create_augroup("NvimJjStatus", { clear = true })

  vim.api.nvim_create_autocmd(
    { "BufEnter", "BufFilePost", "FocusGained", "DirChanged", "BufWritePost" },
    {
      group = group,
      callback = function(args)
        if vim.bo[args.buf].buftype ~= "" then
          return
        end

        if args.event == "DirChanged" or args.event == "BufFilePost" then
          vim.b[args.buf].jj_root = nil
        end

        if args.event == "BufFilePost" and args.buf ~= vim.api.nvim_get_current_buf() then
          return
        end

        local root = M.root(args.buf)
        if not root then
          return
        end

        M.watch_root(root)
        if args.event == "BufWritePost" then
          schedule_snapshot(root)

          return
        end

        if
          args.event == "BufEnter"
          and label_cache[root] ~= nil
          and #(watchers[root] or {}) > 0
        then
          return
        end

        M.refresh_label(root)
      end,
    }
  )

  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      for _, list in pairs(watchers) do
        for _, handle in ipairs(list) do
          if not handle:is_closing() then
            handle:close()
          end
        end
      end

      for _, timer in pairs(debounce_timers) do
        if not timer:is_closing() then
          timer:stop()
          timer:close()
        end
      end

      for _, timer in pairs(snapshot_timers) do
        if not timer:is_closing() then
          timer:stop()
          timer:close()
        end
      end
    end,
  })
end

function M.pick_diff()
  local root = M.root(0)
  if root and vim.fn.executable("jj") == 1 then
    Snacks.picker({
      title = "Jujutsu Diff",
      finder = "diff",
      preview = "diff",
      cmd = "jj",
      args = { "--no-pager", "--color=never", "diff", "--git" },
      cwd = root,
      matcher = { sort_empty = true },
      sort = { fields = { "score:desc", "file", "idx" } },
    })

    return
  end

  Snacks.picker.git_diff()
end

---@param item table
---@return table|false
function M.transform_bookmark_item(item)
  if item.bookmark then
    return item
  end

  local name, info = (item.text or ""):match("^([^\t]+)\t(.*)$")
  if not name then
    return false
  end

  item.bookmark = name
  item.info = info
  item.text = name .. " " .. info

  return item
end

---@param root string
---@param subcmd "new"|"edit"
---@param item? table
local function run_bookmark_action(root, subcmd, item)
  if not item or not item.bookmark then
    return
  end

  vim.system(
    { "jj", subcmd, item.bookmark },
    { cwd = root, text = true },
    vim.schedule_wrap(function(res)
      if res.code ~= 0 then
        vim.notify(vim.trim(res.stderr or ("jj " .. subcmd .. " failed")), vim.log.levels.ERROR)

        return
      end

      M.refresh_label(root)
      local verb = subcmd == "new" and "Created new change on " or "Editing bookmark "
      vim.notify(verb .. item.bookmark, vim.log.levels.INFO)
    end)
  )
end

function M.pick_bookmarks()
  local root = M.root(0)
  if not (root and vim.fn.executable("jj") == 1) then
    Snacks.picker("git_branches")

    return
  end

  local template =
    'name ++ "\t" ++ if(present, normal_target.change_id().shortest(8) ++ " " ++ normal_target.description().first_line(), "(absent)") ++ "\n"'

  Snacks.picker({
    title = "Jujutsu Bookmarks",
    cwd = root,
    finder = "proc",
    cmd = "jj",
    args = {
      "--ignore-working-copy",
      "--no-pager",
      "--color=never",
      "bookmark",
      "list",
      "-T",
      template,
    },
    transform = M.transform_bookmark_item,
    format = function(item)
      return {
        { item.bookmark or "", "SnacksPickerGitBranch" },
        { "  " },
        { item.info or "", "SnacksPickerComment" },
      }
    end,
    preview = function(ctx)
      if not (ctx.item and ctx.item.bookmark) then
        return Snacks.picker.preview.none(ctx)
      end

      Snacks.picker.preview.cmd({
        "jj",
        "--ignore-working-copy",
        "--no-pager",
        "--color=always",
        "log",
        "-r",
        "::" .. ctx.item.bookmark,
        "-n",
        "10",
      }, ctx)
    end,
    actions = {
      jj_edit = function(picker, item)
        picker:close()
        run_bookmark_action(root, "edit", item)
      end,
    },
    win = {
      input = {
        keys = {
          ["<C-e>"] = { "jj_edit", mode = { "i", "n" }, desc = "jj edit bookmark" },
        },
      },
      list = {
        keys = {
          ["<C-e>"] = { "jj_edit", desc = "jj edit bookmark" },
        },
      },
    },
    confirm = function(picker, item)
      picker:close()
      run_bookmark_action(root, "new", item)
    end,
  })
end

return M
