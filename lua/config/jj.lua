local M = {}

local uv = vim.uv
local cache_ttl_s = 15 * 60
local jj_template =
  'change_id.shortest(4) ++ if(empty, "", "*") ++ if(bookmarks, " " ++ bookmarks.join(","))'

local label_cache = {}
local label_inflight = {}
local label_pending = {}
local snapshot_inflight = {}
local snapshot_timers = {}
local explorer_state = {}
local watchers = {}
local debounce_timers = {}

---@param root? string
---@return boolean
function M.is_colocated(root)
  return type(root) == "string" and uv.fs_stat(root .. "/.git") ~= nil
end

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

---@param raw string
---@return string
local function normalize_jj_rename_path(raw)
  local expanded = raw:gsub("{[^{}]* => ([^{}]*)}", "%1")
  if expanded ~= raw then
    return (expanded:gsub("//+", "/"):gsub("^/", ""):gsub("/$", ""))
  end

  local dest = raw:match("^.+ => (.+)$")
  if dest then
    return vim.trim(dest)
  end

  return raw
end

local summary_status_map = {
  M = " M",
  A = " A",
  D = " D",
  R = " R",
  C = " A",
}

---@param line string
---@return { status: string, file: string }?
function M.parse_summary_line(line)
  local code, raw_path = line:match("^([MADRC])%s+(.+)$")
  if not code or not raw_path then
    return nil
  end

  local status = summary_status_map[code]
  local file = normalize_jj_rename_path(vim.trim(raw_path))
  if not status or file == "" then
    return nil
  end

  return { status = status, file = file }
end

---@param summary_stdout string
---@param root string
---@param conflicts_stdout? string
---@return { status: string, file: string }[]
function M.parse_summary(summary_stdout, root, conflicts_stdout)
  local results = {}
  local seen_conflicts = {}

  if conflicts_stdout and conflicts_stdout ~= "" then
    for _, line in ipairs(vim.split(conflicts_stdout, "\n", { plain = true, trimempty = true })) do
      local rel = line:match("^(.-)%s+%d+%-sided conflict")
        or line:match("^(.-)%s%s+")
        or line:match("^(%S+)")
      if rel and rel ~= "" then
        local abs = root .. "/" .. vim.trim(rel)
        seen_conflicts[abs] = true
        results[#results + 1] = { status = "UU", file = abs }
      end
    end
  end

  for _, line in ipairs(vim.split(summary_stdout or "", "\n", { plain = true, trimempty = true })) do
    local entry = M.parse_summary_line(line)
    if entry then
      local abs = root .. "/" .. entry.file
      if not seen_conflicts[abs] then
        results[#results + 1] = { status = entry.status, file = abs }
      end
    end
  end

  return results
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
      if snapshot_inflight[root] then
        return
      end

      snapshot_inflight[root] = true
      vim.system(
        { "jj", "util", "snapshot" },
        { cwd = root, text = true },
        vim.schedule_wrap(function()
          snapshot_inflight[root] = nil
          M.refresh_label(root)
        end)
      )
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

function M.setup_snacks_explorer()
  if M._snacks_wrapped then
    return
  end

  M._snacks_wrapped = true
  local Git = require("snacks.explorer.git")
  local Watch = require("snacks.explorer.watch")

  local orig_refresh = Git.refresh
  local orig_is_dirty = Git.is_dirty
  local orig_update = Git.update
  local orig_watch = Watch.watch

  function Git.refresh(path)
    for root, state in pairs(explorer_state) do
      if path == root or path:find(root .. "/", 1, true) == 1 then
        state.last = 0
      end
    end

    return orig_refresh(path)
  end

  function Git.is_dirty(cwd)
    local jj_root = M.root(cwd)
    if jj_root and not M.is_colocated(jj_root) then
      return explorer_state[jj_root] == nil or explorer_state[jj_root].last == 0
    end

    return orig_is_dirty(cwd)
  end

  function Git.update(cwd, opts)
    local jj_root = M.root(cwd)
    if not jj_root or M.is_colocated(jj_root) or vim.fn.executable("jj") ~= 1 then
      return orig_update(cwd, opts)
    end

    opts = opts or {}
    local ttl = opts.force and 0 or (opts.ttl or cache_ttl_s)
    local now = os.time()
    explorer_state[jj_root] = explorer_state[jj_root] or { tick = 0, last = 0 }
    local state = explorer_state[jj_root]

    if now - state.last < ttl then
      return
    end

    state.last = now
    state.tick = state.tick + 1
    local tick = state.tick

    local summary_done, conflicts_done = false, false
    local summary_ok = false
    local summary_out, conflicts_out = "", ""

    local function finish()
      if not (summary_done and conflicts_done) then
        return
      end

      if not summary_ok then
        return
      end

      if not explorer_state[jj_root] or explorer_state[jj_root].tick ~= tick then
        return
      end

      local results = M.parse_summary(summary_out, jj_root, conflicts_out)
      if uv.fs_stat(jj_root .. "/.jj") then
        results[#results + 1] = { status = "!!", file = jj_root .. "/.jj" }
      end

      local changed = Git._update(cwd, results)
      if changed and opts.on_update then
        opts.on_update()
      end
    end

    vim.system(
      { "jj", "--ignore-working-copy", "--no-pager", "--color=never", "diff", "--summary" },
      { cwd = jj_root, text = true },
      vim.schedule_wrap(function(res)
        summary_ok = res.code == 0
        summary_out = summary_ok and (res.stdout or "") or ""
        summary_done = true
        finish()
      end)
    )

    vim.system(
      { "jj", "--ignore-working-copy", "--no-pager", "--color=never", "resolve", "--list" },
      { cwd = jj_root, text = true },
      vim.schedule_wrap(function(res)
        conflicts_out = res.code == 0 and (res.stdout or "") or ""
        conflicts_done = true
        finish()
      end)
    )
  end

  function Watch.watch()
    for _, picker in ipairs(Snacks.picker.get({ source = "explorer", tab = false })) do
      local jj_root = M.root(picker:cwd())
      if jj_root then
        M.watch_root(jj_root)
      end
    end

    return orig_watch()
  end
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
