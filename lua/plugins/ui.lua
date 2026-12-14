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
    opts = {
      options = {
        show_buffer_close_icons = false,
        show_close_icon = false,
        offsets = {
          {
            filetype = "snacks_layout_box",
            separator = false,
          },
        },
      },
    },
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
