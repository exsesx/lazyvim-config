---@module "snacks"

local header = [[
███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗
████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║
██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║
██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║
██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║
╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝]]

local max_expand_dirs = 200
local skip_expand_dirs = { [".git"] = true, [".jj"] = true }
local no_indent_filetypes = {
  markdown = true,
  ["markdown.mdx"] = true,
  norg = true,
  org = true,
  rmd = true,
}

local function visual_items(picker)
  local from = vim.fn.line("v")
  local to = vim.fn.line(".")
  local items = {}

  for row = math.min(from, to), math.max(from, to) do
    local item = picker.list:get(picker.list:row2idx(row))
    if item and item.file then
      items[#items + 1] = item
    end
  end

  vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)

  return items
end

local jxa_copy_files = [[
ObjC.import("AppKit");
function run(argv) {
  var pb = $.NSPasteboard.generalPasteboard;
  pb.clearContents;
  var urls = $.NSMutableArray.alloc.init;
  for (var i = 0; i < argv.length; i++) {
    urls.addObject($.NSURL.fileURLWithPath(argv[i]));
  }
  if (!pb.writeObjects(urls)) {
    throw new Error("NSPasteboard.writeObjects failed");
  }
}
]]

local function collect_delete_targets(picker)
  local selected = vim.fn.mode():find("^[vV\22]") and visual_items(picker)
    or picker:selected({ fallback = true })
  local root = vim.fs.normalize(picker:cwd())
  local paths = {}
  local dirs = {}
  for _, item in ipairs(selected) do
    local path = Snacks.picker.util.path(item)
    if path then
      local normalized = vim.fs.normalize(path)
      if normalized ~= root then
        paths[#paths + 1] = path
        if item.dir or vim.fn.isdirectory(path) == 1 then
          dirs[#dirs + 1] = vim.fn.fnamemodify(path, ":t")
        end
      end
    end
  end

  if #paths == 0 then
    if #selected > 0 then
      vim.notify("Refusing to delete explorer root", vim.log.levels.WARN)
    end

    return nil, nil
  end

  local what
  if #paths == 1 then
    local label = vim.fn.fnamemodify(paths[1], ":p:~:.")
    what = #dirs == 1 and ("directory " .. label) or label
  elseif #dirs > 0 then
    local preview = table.concat(vim.list_slice(dirs, 1, 3), ", ")
    if #dirs > 3 then
      preview = preview .. ", ..."
    end

    what = ("%d items (including %d %s: %s)"):format(
      #paths,
      #dirs,
      #dirs == 1 and "directory" or "directories",
      preview
    )
  else
    what = #paths .. " files"
  end

  return paths, what
end

local function find_modified_buffers(paths)
  local modified = {}
  local targets = {}
  for _, path in ipairs(paths) do
    targets[#targets + 1] = vim.fs.normalize(path)
  end

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified then
      local name = vim.api.nvim_buf_get_name(buf)
      if name ~= "" then
        local normalized = vim.fs.normalize(name)
        for _, target in ipairs(targets) do
          if normalized == target or normalized:find(target .. "/", 1, true) == 1 then
            modified[#modified + 1] = vim.fn.fnamemodify(name, ":p:~:.")
            break
          end
        end
      end
    end
  end

  return modified
end

local function trash_path(path)
  if vim.fn.executable("trash") ~= 1 then
    return false, "`trash` executable not found on PATH"
  end

  local ok, res = pcall(function()
    return vim.system({ "trash", path }, { text = true }):wait()
  end)
  if not ok then
    return false, tostring(res)
  end

  if res.code ~= 0 then
    local err = vim.trim((res.stderr or "") .. "\n" .. (res.stdout or ""))

    return false, err ~= "" and err or ("trash exited with code " .. tostring(res.code))
  end

  return true
end

local function explorer_remove(picker, permanent)
  local Actions = require("snacks.explorer.actions")
  local Tree = require("snacks.explorer.tree")

  local paths, what = collect_delete_targets(picker)
  if not paths then
    return
  end

  local verb = permanent and "deleting" or "trashing"
  local modified = find_modified_buffers(paths)
  if #modified > 0 then
    vim.notify(
      "Save or discard unsaved changes before " .. verb .. ": " .. table.concat(modified, ", "),
      vim.log.levels.WARN
    )

    return
  end

  local prompt = permanent and ("Permanently delete " .. what .. "?")
    or ("Move " .. what .. " to Trash?")

  Snacks.picker.util.confirm(prompt, function()
    for _, path in ipairs(paths) do
      local ok, err
      if permanent then
        local call_ok, ret = pcall(vim.fn.delete, path, "rf")
        ok = call_ok and ret == 0
        err = type(ret) == "string" and ret or "Unknown error"
      else
        ok, err = trash_path(path)
      end

      if ok then
        Snacks.bufdelete({ file = path })
      else
        local action_name = permanent and "delete" or "trash"
        Snacks.notify.error("Failed to " .. action_name .. " `" .. path .. "`:\n" .. tostring(err))
      end

      Tree:refresh(vim.fs.dirname(path))
    end

    picker.list:set_selected()
    Actions.update(picker)
  end)
end

local function explorer_trash(picker)
  return explorer_remove(picker, false)
end

local function explorer_delete(picker)
  return explorer_remove(picker, true)
end

local function explorer_yank_files(picker)
  local selected = vim.fn.mode():find("^[vV\22]") and visual_items(picker)
    or picker:selected({ fallback = true })
  if #selected == 0 then
    return
  end

  local paths = {}
  for _, item in ipairs(selected) do
    local path = Snacks.picker.util.path(item)
    if path then
      paths[#paths + 1] = vim.fn.fnamemodify(path, ":p")
    end
  end

  if #paths == 0 then
    return
  end

  picker.list:set_selected()

  if vim.fn.has("mac") == 1 and vim.fn.executable("osascript") == 1 then
    local cmd = { "osascript", "-l", "JavaScript", "-e", jxa_copy_files }
    vim.list_extend(cmd, paths)
    vim.system(
      cmd,
      { text = true },
      vim.schedule_wrap(function(res)
        if res.code ~= 0 then
          vim.notify(
            "Failed to copy files: " .. vim.trim(res.stderr or "osascript error"),
            vim.log.levels.ERROR
          )

          return
        end

        vim.notify(
          "Copied " .. #paths .. (#paths == 1 and " file" or " files") .. " to macOS clipboard"
        )
      end)
    )

    return
  end

  local reg = vim.v.register ~= "" and vim.v.register or "+"
  vim.fn.setreg(reg, table.concat(paths, "\n"), "l")
  vim.notify("Yanked " .. #paths .. (#paths == 1 and " path" or " paths"))
end

local function explorer_oil(picker)
  local dir = picker:dir()
  local main = picker.main
  picker:close()

  if main and vim.api.nvim_win_is_valid(main) then
    vim.api.nvim_set_current_win(main)
  end

  require("oil").open(dir)
end

local function explorer_expand_all(picker)
  local Actions = require("snacks.explorer.actions")
  local Tree = require("snacks.explorer.tree")

  local root = Tree:find(picker:cwd())
  local filter = Tree:filter(picker.opts)
  local expanded = 0
  local capped = false

  local function expand_recursive(node)
    if capped then
      return
    end

    node.open = true
    if not node.expanded then
      Tree:expand(node)
    end

    expanded = expanded + 1
    if expanded >= max_expand_dirs then
      capped = true

      return
    end

    local children = vim.tbl_values(node.children)
    table.sort(children, function(a, b)
      return a.name < b.name
    end)

    for _, child in ipairs(children) do
      if child.dir and not skip_expand_dirs[child.name] and filter(child) then
        expand_recursive(child)
        if capped then
          return
        end
      end
    end
  end

  expand_recursive(root)
  Actions.update(picker, { refresh = true })

  if capped then
    vim.notify(
      ("Stopped expanding after %d directories"):format(max_expand_dirs),
      vim.log.levels.WARN
    )
  end
end

local function explorer_open_visual(picker)
  local Actions = require("snacks.explorer.actions")
  local Tree = require("snacks.explorer.tree")

  local items = visual_items(picker)
  if #items == 0 then
    return
  end

  local has_files = false
  local has_dirs = false
  local has_open_dir = false

  for _, item in ipairs(items) do
    if item.dir then
      has_dirs = true
      if item.open then
        has_open_dir = true
      end
    else
      has_files = true
    end
  end

  if has_dirs then
    if has_open_dir then
      for _, item in ipairs(items) do
        if item.dir and item.open then
          Tree:close(item.file)
        end
      end
    else
      for _, item in ipairs(items) do
        if item.dir and not item.open then
          Tree:open(item.file)
        end
      end
    end

    Actions.update(picker, { refresh = true })
  elseif has_files then
    if picker.opts and picker.opts.jump and picker.opts.jump.close and picker.close then
      picker:close()
    end

    if picker.main and vim.api.nvim_win_is_valid(picker.main) then
      vim.api.nvim_set_current_win(picker.main)
    end

    for _, item in ipairs(items) do
      if not item.dir then
        vim.cmd("edit " .. vim.fn.fnameescape(item.file))
      end
    end
  end
end

local function explorer_confirm(picker, item, action)
  if vim.fn.mode():find("^[vV\22]") then
    explorer_open_visual(picker)

    return
  end

  return require("snacks.explorer.actions").actions.confirm(picker, item, action)
end

local explorer_toggle_ns = vim.api.nvim_create_namespace("user_snacks_explorer_toggles")
local explorer_toggle_order = { "hidden", "ignored", "follow", "modified", "regex" }

local function render_explorer_toggles(picker)
  if not (picker and picker.input and picker.input.win and picker.input.win:buf_valid()) then
    return
  end

  local buf = picker.input.win.buf
  local chunks = {}

  for _, name in ipairs(explorer_toggle_order) do
    local toggle = picker.opts.toggles and picker.opts.toggles[name]
    if toggle then
      local spec = type(toggle) == "string" and { icon = toggle } or toggle
      local want = spec.value == nil and true or spec.value
      if spec.enabled ~= false and picker.opts[name] == want and spec.icon then
        local hl = "SnacksPickerToggle"
          .. table.concat(vim.tbl_map(function(part)
            return part:sub(1, 1):upper() .. part:sub(2)
          end, vim.split(name, "_")))

        chunks[#chunks + 1] = { " " .. spec.icon .. " ", hl }
        chunks[#chunks + 1] = { " ", "SnacksPickerInput" }
      end
    end
  end

  if #chunks == 0 then
    vim.api.nvim_buf_del_extmark(buf, explorer_toggle_ns, 1)

    return
  end

  vim.api.nvim_buf_set_extmark(buf, explorer_toggle_ns, 0, 0, {
    id = 1,
    virt_text = chunks,
    virt_text_pos = "right_align",
    priority = 5000,
  })
end

local function picker_trouble_open(picker)
  local ok, trouble_snacks = pcall(require, "trouble.sources.snacks")
  if not ok then
    return Snacks.picker.actions.qflist(picker)
  end

  local selected = picker:selected()
  local raw = #selected > 0 and selected or picker:items()
  local next_items = {}

  for _, item in ipairs(raw) do
    if not item.dir then
      local path = Snacks.picker.util.path(item)
      local valid_buf = type(item.buf) == "number" and vim.api.nvim_buf_is_valid(item.buf)
      if path and path ~= "" and vim.fn.isdirectory(path) == 0 then
        local normalized = path == item.file and item
          or vim.tbl_extend("force", {}, item, { file = path })
        next_items[#next_items + 1] = trouble_snacks.item(normalized)
      elseif valid_buf then
        next_items[#next_items + 1] = trouble_snacks.item(item)
      end
    end
  end

  if #next_items == 0 then
    Snacks.notify.warn("No files to send to Trouble")

    return
  end

  trouble_snacks.items = next_items
  picker:close()
  vim.schedule(function()
    require("trouble").open({ mode = trouble_snacks.mode() })
  end)
end

local function input_title_width(title)
  if type(title) == "string" then
    return vim.api.nvim_strwidth(title)
  end

  if type(title) ~= "table" then
    return 0
  end

  local width = 0

  for _, chunk in ipairs(title) do
    local text = type(chunk) == "table" and chunk[1] or chunk
    if type(text) == "string" then
      width = width + vim.api.nvim_strwidth(text)
    end
  end

  return width
end

local diff_headers_flattened = false

local function flatten_diff_headers()
  if diff_headers_flattened then
    return
  end

  diff_headers_flattened = true

  local diff = require("snacks.picker.util.diff")
  if
    type(diff.format_block_header) ~= "function" or type(diff.format_hunk_header) ~= "function"
  then
    return
  end

  local format_block_header = diff.format_block_header

  diff.format_block_header = function(ctx)
    local lines = format_block_header(ctx)
    if #lines ~= 3 then
      return lines
    end

    local opens_preview = ctx.diff.blocks[1] == ctx.block and #(ctx.diff.header or {}) == 0
    if opens_preview then
      return { lines[2] }
    end

    return { {}, lines[2] }
  end

  diff.format_hunk_header = function(parse)
    local header = { { "  " }, { "\u{f4d2} ", "SnacksDiffContextLineNr" }, { " " } }
    Snacks.picker.highlight.extend(header, parse.context)

    return { {}, header }
  end
end

local project_markers = { { "package.json", "go.mod", "Cargo.toml", "pyproject.toml" } }
local project_roots = {}

local function nested_project_root(path, cwd)
  local dir = vim.fs.dirname(path)
  local root = project_roots[dir]

  if root == nil then
    root = vim.fs.root(dir, project_markers) or false
    project_roots[dir] = root
  end

  if not root or not vim.startswith(root, cwd .. "/") then
    return nil
  end

  return root
end

local function grep_format(item, picker)
  local path = Snacks.picker.util.path(item)
  if not path then
    return Snacks.picker.format.file(item, picker)
  end

  local file_opts = picker.opts.formatters.file
  local cwd = vim.fs.normalize(picker:cwd())
  local root = nested_project_root(path, cwd)
  local ret = {}

  if picker.opts.icons.files.enabled ~= false then
    local icon, icon_hl = Snacks.util.icon(path, "file", { fallback = picker.opts.icons.files })
    ret[#ret + 1] =
      { Snacks.picker.util.align(icon, file_opts.icon_width or 2), icon_hl, virtual = true }
  end

  ret[#ret + 1] = {
    "",
    resolve = function(max_width)
      local width = math.max(max_width, file_opts.min_width or 40)
      local base_dir = cwd
      local chunks = {}

      if root then
        local project = root:sub(#cwd + 2)
        chunks[#chunks + 1] = { project, "SnacksPickerDirectory", field = "file" }
        chunks[#chunks + 1] = { "/", "SnacksPickerDir", field = "file" }
        width = math.max(width - vim.api.nvim_strwidth(project) - 1, 20)
        base_dir = root
      end

      local rest =
        Snacks.picker.util.truncpath(path, width, { cwd = base_dir, kind = file_opts.truncate })
      local dir, name = rest:match("^(.*)/(.+)$")

      if dir then
        chunks[#chunks + 1] = { dir .. "/", "SnacksPickerDir", field = "file" }
      end

      chunks[#chunks + 1] = { name or rest, "SnacksPickerFile", field = "file" }

      return chunks
    end,
  }

  if item.pos and item.pos[1] > 0 then
    ret[#ret + 1] = { ":", "SnacksPickerDelim" }
    ret[#ret + 1] = { tostring(item.pos[1]), "SnacksPickerRow" }
  end

  ret[#ret + 1] = { "  " }

  if item.line then
    if item.positions then
      local offset = Snacks.picker.highlight.offset(ret)
      Snacks.picker.highlight.matches(ret, item.positions, offset)
    end

    Snacks.picker.highlight.format(item, item.line, ret)
    ret[#ret + 1] = { " " }
  end

  return ret
end

local grep_rows = {
  format = grep_format,
  regex = false,
  matcher = { sort_empty = true },
  sort = { fields = { "score:desc", "file", "idx" } },
}

return {
  "snacks.nvim",
  keys = {
    {
      "<leader><space>",
      function()
        Snacks.picker.smart({ cwd = LazyVim.root() })
      end,
      desc = "Smart Open",
    },
    {
      "<leader>fl",
      function()
        local file = vim.api.nvim_buf_get_name(0)
        if file == "" then
          Snacks.explorer({ cwd = LazyVim.root() })

          return
        end

        local explorer = Snacks.explorer.reveal({ file = file })
        if explorer then
          explorer:focus()
        end
      end,
      desc = "Reveal File in Explorer",
    },
    {
      "<leader>fd",
      function()
        require("config.jj").pick_diff()
      end,
      desc = "Find Diff (jj / git)",
    },
    {
      "<leader>fB",
      function()
        require("config.jj").pick_bookmarks()
      end,
      desc = "Find Bookmarks / Branches",
    },
    {
      "<leader>gj",
      function()
        local root = vim.fs.root(0, ".jj")
        if not root then
          vim.notify("Not in a Jujutsu (.jj) workspace", vim.log.levels.WARN)
          return
        end

        if vim.fn.executable("jjui") == 1 then
          Snacks.terminal("jjui", { cwd = root, win = { style = "float" } })
          return
        end

        Snacks.terminal({ "jj", "log" }, {
          cwd = root,
          auto_close = false,
          win = { style = "float" },
        })
      end,
      desc = "Jujutsu (jjui / jj log)",
    },
  },
  ---@type snacks.Config
  opts = {
    image = {
      enabled = not vim.g.lite_mode,
      doc = {
        inline = false,
        float = true,
        max_width = 60,
        max_height = 24,
      },
      math = {
        enabled = false,
      },
    },
    indent = {
      enabled = true,
      filter = function(buf)
        return vim.g.snacks_indent ~= false
          and vim.b[buf].snacks_indent ~= false
          and vim.bo[buf].buftype == ""
          and not no_indent_filetypes[vim.bo[buf].filetype]
      end,
      scope = {
        enabled = true,
      },
    },
    scroll = { enabled = false },
    words = {
      modes = { "n", "c" },
      filter = function(buf)
        return vim.g.snacks_words ~= false
          and vim.b[buf].snacks_words ~= false
          and not no_indent_filetypes[vim.bo[buf].filetype]
      end,
    },
    explorer = {
      enabled = true,
      trash = true,
    },
    notifier = {
      top_down = false,
      width = { min = 24, max = 0.8 },
    },
    dashboard = {
      width = math.max(28, math.min(60, vim.o.columns - 4)),
      preset = {
        header = vim.o.columns < 56 and "NEOVIM" or header,
      },
    },
    scratch = {
      win_by_ft = {
        typescript = {
          keys = {
            ["source"] = {
              "<cr>",
              function(self)
                local function notify(message, level)
                  vim.notify(message, level, {
                    id = "typescript_scratch",
                    title = "Scratch",
                    opts = function(notif)
                      notif.ft = "typescript"
                    end,
                  })
                end

                if vim.fn.executable("bun") ~= 1 then
                  notify("Bun is not available on PATH", vim.log.levels.ERROR)

                  return
                end

                local saved, save_error = pcall(vim.api.nvim_buf_call, self.buf, function()
                  vim.cmd("silent write")
                end)
                if not saved or vim.bo[self.buf].modified then
                  notify(
                    "Could not save scratch: " .. tostring(save_error or "buffer is still modified"),
                    vim.log.levels.ERROR
                  )

                  return
                end

                local started, spawn_error = pcall(
                  vim.system,
                  { "bun", "run", vim.api.nvim_buf_get_name(self.buf) },
                  { text = true },
                  vim.schedule_wrap(function(result)
                    local output = vim.trim(result.stdout or "")
                    local stderr = vim.trim(result.stderr or "")
                    if stderr ~= "" then
                      output = output == "" and stderr or output .. "\n" .. stderr
                    end

                    local level = stderr == "" and vim.log.levels.INFO or vim.log.levels.WARN
                    if result.code ~= 0 then
                      output = "Bun exited with code "
                        .. result.code
                        .. (output == "" and "" or "\n" .. output)
                      level = vim.log.levels.ERROR
                    elseif output == "" then
                      output = "Completed without output"
                    end

                    notify(output, level)
                  end)
                )
                if not started then
                  notify("Could not start Bun: " .. tostring(spawn_error), vim.log.levels.ERROR)
                end
              end,
              desc = "Run buffer (bun)",
              mode = { "n", "x" },
            },
          },
        },
      },
    },
    picker = {
      config = flatten_diff_headers,
      previewers = {
        diff = {
          style = "fancy",
          wo = {
            statuscolumn = "",
          },
        },
      },
      layout = {
        fullscreen = false,
      },
      formatters = {
        file = {
          filename_first = true,
        },
      },
      toggles = {
        follow = " f",
        hidden = " h",
        ignored = " i",
        modified = " m",
        regex = { icon = " R", value = true },
      },
      actions = {
        trouble_open = picker_trouble_open,
      },
      win = {
        input = {
          keys = {
            ["<a-o>"] = { "toggle_ignored", mode = { "i", "n" } },
            ["<a-i>"] = { "toggle_hidden", mode = { "i", "n" } },
            ["<a-t>"] = { "trouble_open", mode = { "i", "n" } },
            ["<c-q>"] = { "trouble_open", mode = { "i", "n" } },
          },
        },
        list = {
          keys = {
            ["<a-o>"] = "toggle_ignored",
            ["<a-i>"] = "toggle_hidden",
            ["<a-t>"] = "trouble_open",
            ["<c-q>"] = "trouble_open",
          },
        },
      },
      layouts = {
        vertical = {
          layout = {
            width = 0.85,
            min_width = 40,
            height = 0.85,
            min_height = 15,
          },
        },
        select = {
          hidden = { "preview", "input" },
          auto_hide = { "input" },
          layout = {
            width = 0.9,
            min_width = 30,
            max_width = 72,
            border = "rounded",
          },
        },
      },
      sources = {
        select = {
          focus = "list",
        },
        files = {
          exclude = { ".jj" },
          matcher = { frecency = true, cwd_bonus = true },
        },
        grep = vim.tbl_extend("force", { exclude = { ".jj" } }, grep_rows),
        grep_word = grep_rows,
        grep_buffers = grep_rows,
        recent = {
          matcher = { frecency = true, cwd_bonus = true },
        },
        buffers = {
          matcher = { frecency = true, cwd_bonus = true },
        },
        projects = {
          patterns = { ".jj", ".git", "_darcs", ".hg", ".bzr", ".svn", "package.json", "Makefile" },
        },
        explorer = {
          exclude = { ".jj" },
          on_show = function(picker)
            if not picker._explorer_toggle_hook then
              picker._explorer_toggle_hook = true
              local update_titles = picker.update_titles
              picker.update_titles = function(self, ...)
                local ret = update_titles(self, ...)
                render_explorer_toggles(self)

                return ret
              end
            end

            render_explorer_toggles(picker)
          end,
          config = function(opts)
            opts = require("snacks.picker.source.explorer").setup(opts)

            local base_layout = opts.layout
            if type(base_layout) == "string" then
              base_layout = { preset = base_layout }
            end

            opts.layout = vim.tbl_extend("force", base_layout or {}, {
              config = function(layout)
                for _, box in ipairs(layout.layout) do
                  if box.win == "input" then
                    box.border = "none"
                    box.title = nil
                  end
                end

                local floating = vim.o.columns < 65
                opts.auto_close = floating
                opts.jump = vim.tbl_extend("force", opts.jump or {}, { close = floating })

                if floating then
                  layout.layout.position = "float"
                  layout.layout.width = 0.85
                  layout.layout.min_width = 24
                  layout.layout.height = 0.85
                  layout.layout.border = "rounded"
                else
                  layout.layout.position = "left"
                  layout.layout.width = math.max(24, math.min(40, math.floor(vim.o.columns * 0.4)))
                  layout.layout.min_width = 24
                  layout.layout.height = 0
                  layout.layout.border = "none"
                end
              end,
            })

            return opts
          end,
          icons = {
            git = {
              added = "",
              modified = "",
              deleted = "✖",
              renamed = "󰁕",
              untracked = "",
              ignored = " ",
              staged = "󰱒",
              unmerged = " ",
            },
          },
          actions = {
            explorer_confirm = explorer_confirm,
            explorer_delete = explorer_delete,
            explorer_expand_all = explorer_expand_all,
            explorer_oil = explorer_oil,
            explorer_trash = explorer_trash,
            explorer_yank_files = explorer_yank_files,
          },
          win = {
            list = {
              keys = {
                ["<CR>"] = { "explorer_confirm", mode = { "n", "x" } },
                ["l"] = { "explorer_confirm", mode = { "n", "x" } },
                ["d"] = { "explorer_trash", mode = { "n", "x" } },
                ["D"] = { "explorer_delete", mode = { "n", "x" } },
                ["s"] = { function() end, mode = { "n", "x" } },
                ["Y"] = { "explorer_yank_files", mode = { "n", "x" } },
                ["-"] = "explorer_oil",
                ["z"] = "explorer_close_all",
                ["Z"] = "explorer_expand_all",
              },
            },
          },
        },
      },
    },
    styles = {
      input = {
        relative = "cursor",
        row = -3,
        col = 0,
        width = function(win)
          local max_width = math.max(20, vim.o.columns - 4)
          local desired = math.max(36, input_title_width(win.opts.title) + 2)

          return math.min(desired, max_width)
        end,
      },
      notification = {
        wo = {
          winblend = 0,
          wrap = true,
        },
      },
    },
  },
}
