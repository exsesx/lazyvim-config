-- Noice's default cmdline popup is at least 60 columns wide, which overflows narrow panes.
local function cmdline_min_width()
  return math.min(60, vim.o.columns - 6)
end

return {
  -- https://github.com/folke/noice.nvim
  {
    "folke/noice.nvim",
    init = function()
      -- Views keep the options they were created with, so update the live popup on resize.
      vim.api.nvim_create_autocmd("VimResized", {
        group = vim.api.nvim_create_augroup("NoiceCmdlineWidth", { clear = true }),
        callback = function()
          if not package.loaded["noice.view"] then
            return
          end

          for _, entry in ipairs(require("noice.view")._views) do
            if entry.opts.view == "cmdline_popup" then
              entry.view._view_opts.size.min_width = cmdline_min_width()
            end
          end
        end,
      })
    end,
    opts = {
      presets = {
        lsp_doc_border = true,
        inc_rename = true,
      },
      views = {
        cmdline_popup = {
          size = { min_width = cmdline_min_width() },
        },
        hover = {
          border = { style = "rounded" },
        },
        mini = {
          win_options = {
            winblend = 0,
          },
        },
      },
      lsp = {
        hover = {
          -- Set not show a message if hover is not available
          -- ex: shift+k on Typescript code
          silent = true,
        },
        signature = {
          auto_open = {
            enabled = false,
          },
        },
      },
    },
  },
}
