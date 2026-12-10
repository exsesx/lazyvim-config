local prose_filetypes = {
  [""] = true,
  gitcommit = true,
  markdown = true,
  ["markdown.mdx"] = true,
  text = true,
}

local automatic_prose_sources = {
  lsp = true,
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

return {
  {
    "Saghen/blink.cmp",
    opts = {
      keymap = {
        preset = "enter",
        ["<Tab>"] = {
          LazyVim.cmp.map({ "snippet_forward" }),
          function(cmp)
            -- NOTE: Inspired by - https://github.com/hrsh7th/nvim-cmp/wiki/Example-mappings#confirm-candidate-on-tab-immediately-when-theres-only-one-completion-entry
            local completion_list = require("blink.cmp.completion.list")

            local non_snippet_items = vim.tbl_filter(function(item)
              return item.source_id ~= "snippets"
            end, completion_list.items)

            local count = #non_snippet_items

            local entry = cmp.get_selected_item() or {}

            if count == 1 and entry.detail == "Emmet Abbreviation" then
              return cmp.select_and_accept()
            end

            return false
          end,
          "select_next",
          "fallback",
        },
        ["<S-Tab>"] = { "snippet_backward", "select_prev", "fallback" },
      },
      fuzzy = {
        sorts = {
          "exact",
          "score",
          "sort_text",
        },
      },
      completion = {
        keyword = {
          range = "prefix",
        },
        list = { selection = { preselect = true, auto_insert = false } },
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
                  local kind_icon, _, is_default = require("mini.icons").get("lsp", ctx.kind)

                  if is_default and ctx.kind_icon then
                    return ctx.kind_icon
                  end

                  return kind_icon
                end,
                highlight = function(ctx)
                  local _, hl, _ = require("mini.icons").get("lsp", ctx.kind)
                  return hl
                end,
              },
            },
          },
        },
        documentation = {
          window = {
            border = "rounded",
            -- Below this width, open the docs under the menu instead of squeezing them beside it.
            desired_min_width = 30,
          },
        },
      },
    },
  },
}
