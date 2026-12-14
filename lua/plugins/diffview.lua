return {
  -- NOTE: https://github.com/sindrets/diffview.nvim

  "sindrets/diffview.nvim",
  cmd = { "DiffviewOpen", "DiffviewFileHistory" },
  opts = function()
    local actions = require("diffview.actions")

    -- Stack the diff and move the file panel below it when side-by-side panes would be too narrow.
    local layout = vim.o.columns < 100 and "diff2_vertical" or "diff2_horizontal"

    return {
      view = {
        default = { layout = layout },
        file_history = { layout = layout },
      },
      file_panel = {
        win_config = function()
          if vim.o.columns < 100 then
            return { position = "bottom", height = 8 }
          end

          return { position = "left", width = 35 }
        end,
      },
      hooks = {
        diff_buf_read = function()
          vim.opt_local.wrap = false
          vim.opt_local.list = false
          vim.opt_local.cursorline = false
        end,
      },
      keymaps = {
        view = {
          {
            "n",
            "q",
            actions.close,
            { desc = "Close" },
          },
        },
        file_panel = {
          {
            "n",
            "q",
            actions.close,
            { desc = "Close" },
          },
        },
        file_history_panel = {
          {
            "n",
            "q",
            actions.close,
            { desc = "Close" },
          },
        },
      },
    }
  end,
  keys = {
    -- https://github.com/sindrets/diffview.nvim/issues/302#issuecomment-1678397129
    {
      "<leader>gdd",
      "<cmd>DiffviewOpen<cr>",
      desc = "Diffview",
    },
    -- gdf and gdo inspired by https://www.reddit.com/r/neovim/comments/1f7jj15/comment/ll9ial8
    {
      "<leader>gdf",
      function()
        vim.ui.input({ prompt = "Diffview file history: ", completion = "file" }, function(input)
          if not input then
            return
          end

          local target = vim.trim(input)
          if target == "" then
            return
          end

          require("diffview").file_history(nil, { target })
        end)
      end,
      desc = "Diffview File History",
    },
    {
      "<leader>gdo",
      function()
        vim.ui.input({ prompt = "Diffview revision: " }, function(input)
          if not input then
            return
          end

          local rev = vim.trim(input)
          vim.cmd(rev == "" and "DiffviewOpen" or ("DiffviewOpen " .. rev))
        end)
      end,
      desc = "Diffview Open",
    },
  },
}
