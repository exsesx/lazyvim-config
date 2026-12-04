return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "swift" } },
  },

  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        sourcekit = {
          mason = false, -- SourceKit-LSP comes with the Swift toolchain.
          filetypes = { "swift" },
        },
      },
    },
  },

  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        swift = { "swift" },
      },
    },
  },

  {
    "mfussenegger/nvim-dap",
    optional = true,
    opts = function()
      local dap = require("dap")

      -- Use Xcode's Swift-capable LLDB instead of a generic LLVM adapter.
      dap.adapters.swift = {
        type = "executable",
        command = "xcrun",
        args = { "lldb-dap" },
      }

      dap.configurations.swift = {
        {
          name = "Launch Swift executable",
          type = "swift",
          request = "launch",
          program = function()
            return require("dap.utils").pick_file({ executables = true })
          end,
          cwd = "${workspaceFolder}",
        },
        {
          name = "Attach to Swift process",
          type = "swift",
          request = "attach",
          pid = require("dap.utils").pick_process,
          cwd = "${workspaceFolder}",
        },
      }
    end,
  },
}
