return {
  {
    "mfussenegger/nvim-dap",
    optional = true,
    keys = {
      {
        "<leader>dO",
        function()
          require("dap").step_out()
        end,
        desc = "Step Out",
      },
      {
        "<leader>do",
        function()
          require("dap").step_over()
        end,
        desc = "Step Over",
      },
    },
  },
  {
    "theHamsta/nvim-dap-virtual-text",
    optional = true,
    opts = function()
      if vim.o.columns < 100 then
        return { virt_text_pos = "eol" }
      end

      return { virt_text_win_col = 80 }
    end,
  },
}
