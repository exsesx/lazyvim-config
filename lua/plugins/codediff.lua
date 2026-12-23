return {
  "esmuellert/codediff.nvim",
  cmd = "CodeDiff",
  opts = function()
    local narrow = vim.o.columns < 100

    return {
      diff = {
        layout = narrow and "inline" or "side-by-side",
      },
      explorer = {
        position = narrow and "bottom" or "left",
        width = 35,
        height = 8,
      },
    }
  end,
  keys = {
    {
      "<leader>gdd",
      "<cmd>CodeDiff<cr>",
      desc = "Diff Changes",
    },
    {
      "<leader>gdf",
      function()
        vim.ui.input({ prompt = "Diff file history: ", completion = "file" }, function(input)
          if not input then
            return
          end

          local target = vim.trim(input)
          if target == "" then
            return
          end

          vim.cmd("CodeDiff history " .. vim.fn.fnameescape(target))
        end)
      end,
      desc = "Diff File History",
    },
    {
      "<leader>gdo",
      function()
        vim.ui.input({ prompt = "Diff revision: " }, function(input)
          if not input then
            return
          end

          vim.cmd(vim.trim("CodeDiff " .. input))
        end)
      end,
      desc = "Diff Revision",
    },
  },
}
