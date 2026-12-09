return {
  {
    "akinsho/bufferline.nvim",
    optional = true,
    opts = function(_, opts)
      opts.options.show_buffer_close_icons = false
      opts.options.show_close_icon = false
      opts.options.max_name_length = 16
      opts.options.tab_size = 14
      opts.options.truncate_names = true
      opts.options.separator_style = { "", "" }
      opts.options.groups = {
        items = {
          require("bufferline.groups").builtin.pinned:with({ icon = "" }),
        },
      }

      return opts
    end,
  },
}
