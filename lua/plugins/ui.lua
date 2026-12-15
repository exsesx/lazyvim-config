return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "phase",
    },
  },

  {
    "akinsho/bufferline.nvim",
    optional = true,
    opts = function(_, opts)
      opts.options = vim.tbl_deep_extend("force", opts.options or {}, {
        show_buffer_close_icons = false,
        show_close_icon = false,
        max_name_length = 16,
        tab_size = 14,
        truncate_names = true,
        separator_style = { "", "" },
        offsets = {
          {
            filetype = "snacks_layout_box",
            separator = false,
          },
        },
        groups = {
          items = {
            require("bufferline.groups").builtin.pinned:with({ icon = "" }),
          },
        },
      })

      return opts
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter-context",
    optional = true,
    opts = {
      max_lines = 2,
      min_window_height = 20,
    },
  },

  {
    "folke/todo-comments.nvim",
    opts = {
      highlight = {
        before = "",
        keyword = "fg",
        after = "fg",
      },
    },
  },
}
