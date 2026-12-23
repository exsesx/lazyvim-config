local prose_filetypes = {
  [""] = true,
  gitcommit = true,
  jjdescription = true,
  markdown = true,
  ["markdown.mdx"] = true,
  text = true,
}

local automatic_prose_sources = {
  lsp = true,
  markdown = true,
  path = true,
}

local function should_auto_show(ctx, items)
  if not prose_filetypes[vim.bo[ctx.bufnr].filetype] then
    return true
  end

  return vim.iter(items):any(function(item)
    return automatic_prose_sources[item.source_id] == true
  end)
end

local kind_cache = {}

local function get_kind_icon(kind)
  local entry = kind_cache[kind]
  if entry == nil then
    local icon, hl, is_default = require("mini.icons").get("lsp", kind)
    entry = { icon = icon, hl = hl, is_default = is_default }
    kind_cache[kind] = entry
  end

  return entry
end

local sql_filetypes = { "sql", "mysql", "plsql" }

return {
  {
    "Saghen/blink.cmp",
    init = function(plugin)
      if type(plugin.dependencies) == "table" then
        plugin.dependencies = vim.tbl_filter(function(dep)
          return type(dep) ~= "string" or not dep:find("vim%-dadbod%-completion")
        end, plugin.dependencies)
      end
    end,
    opts = function(_, opts)
      opts.sources = opts.sources or {}
      if type(opts.sources.default) == "table" then
        opts.sources.default = vim.tbl_filter(function(src)
          if src == "dadbod" then
            return false
          end

          return not (vim.g.lite_mode and src == "lazydev")
        end, opts.sources.default)
      end

      opts.sources.per_filetype = opts.sources.per_filetype or {}
      for _, ft in ipairs(sql_filetypes) do
        opts.sources.per_filetype[ft] = { inherit_defaults = true, "dadbod" }
      end

      if vim.g.lite_mode then
        if type(opts.sources.per_filetype.lua) == "table" then
          opts.sources.per_filetype.lua = vim.tbl_filter(function(src)
            return src ~= "lazydev"
          end, opts.sources.per_filetype.lua)
        end

        if type(opts.sources.providers) == "table" then
          opts.sources.providers.lazydev = nil
        end
      end

      opts.keymap = vim.tbl_deep_extend("force", opts.keymap or {}, {
        preset = "enter",
        ["<CR>"] = {
          function(cmp)
            if cmp.is_menu_visible() then
              return cmp.accept()
            end
          end,
          "fallback",
        },
        ["<Tab>"] = {
          LazyVim.cmp.map({ "snippet_forward" }),
          function(cmp)
            local entry = cmp.get_selected_item()
            if not entry or entry.detail ~= "Emmet Abbreviation" then
              return false
            end

            local non_snippet_count = 0
            for _, item in ipairs(cmp.get_items()) do
              if item.source_id ~= "snippets" then
                non_snippet_count = non_snippet_count + 1
                if non_snippet_count > 1 then
                  return false
                end
              end
            end

            if non_snippet_count == 1 then
              return cmp.select_and_accept()
            end

            return false
          end,
          "select_next",
          "fallback",
        },
        ["<S-Tab>"] = { "snippet_backward", "select_prev", "fallback" },
      })

      opts.cmdline = vim.tbl_deep_extend("force", opts.cmdline or {}, {
        keymap = {
          ["<Up>"] = { "select_prev", "fallback" },
          ["<Down>"] = { "select_next", "fallback" },
          ["<C-d>"] = {
            function(cmp)
              return cmp.select_next({ count = 5 })
            end,
            "fallback",
          },
          ["<C-u>"] = {
            function(cmp)
              return cmp.select_prev({ count = 5 })
            end,
            "fallback",
          },
        },
      })

      opts.fuzzy = vim.tbl_deep_extend("force", opts.fuzzy or {}, {
        sorts = {
          "exact",
          "score",
          "sort_text",
        },
      })

      opts.completion = vim.tbl_deep_extend("force", opts.completion or {}, {
        keyword = {
          range = "prefix",
        },
        list = { selection = { preselect = true, auto_insert = false } },
        ghost_text = {
          enabled = function()
            return not prose_filetypes[vim.bo.filetype]
          end,
        },
        menu = {
          auto_show = should_auto_show,
          border = "rounded",
          draw = {
            columns = {
              { "kind_icon", "label", "label_description", gap = 1 },
              { "kind", gap = 1 },
            },
            components = {
              kind_icon = {
                ellipsis = false,
                text = function(ctx)
                  local icon = get_kind_icon(ctx.kind)
                  if icon.is_default and ctx.kind_icon then
                    return ctx.kind_icon
                  end

                  return icon.icon
                end,
                highlight = function(ctx)
                  return { { group = get_kind_icon(ctx.kind).hl, priority = 20000 } }
                end,
              },
            },
          },
        },
        documentation = {
          window = {
            border = "rounded",
            desired_min_width = 30,
          },
        },
      })

      return opts
    end,
  },
}
