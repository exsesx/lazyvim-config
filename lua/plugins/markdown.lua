local markdownlint_config = os.getenv("HOME") .. "/.markdownlint-cli2.yaml"

return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown", "markdown.mdx", "norg", "rmd", "org", "codecompanion" },
    opts = {
      anti_conceal = {
        enabled = false,
      },
      win_options = {
        conceallevel = {
          default = 0,
        },
        concealcursor = {
          rendered = "nc",
        },
      },
      sign = {
        enabled = false,
      },
      latex = {
        enabled = false,
      },
      heading = {
        position = "inline",
        icons = { "▌ ", "▍ ", "▎ ", "▏ ", "▏ ", "▏ " },
      },
      code = {
        left_pad = 1,
        right_pad = 2,
        language_pad = 1,
        inline_pad = 1,
        highlight_border = false,
      },
      checkbox = {
        enabled = true,
      },
      bullet = {
        icons = { "•", "◦", "▪", "▫" },
      },
      pipe_table = {
        preset = "round",
        cell = "raw",
        wrap = false,
      },
      quote = {
        icon = "▎",
      },
      link = {
        custom = {
          jira = { icon = "󰌃 ", pattern = "atlassian%.net", kind = "url" },
          sentry = { icon = "󰐷 ", pattern = "sentry%.io", kind = "url" },
          opensearch = { icon = "󰍉 ", pattern = "opensearch%.", kind = "url" },
        },
      },
      completions = {
        blink = {
          enabled = true,
        },
      },
      custom_handlers = {
        markdown_inline = {
          parse = function(ctx)
            local marks = require("render-markdown.handler.markdown_inline").parse(ctx)
            for _, mark in ipairs(marks) do
              if mark.conceal == "link" and mark.opts.virt_text_pos == "inline" then
                mark.opts.hl_mode = "replace"
              end
            end

            return marks
          end,
        },
      },
    },
  },
  {
    "neovim/nvim-lspconfig",
    optional = true,
    opts = {
      servers = {
        marksman = {
          capabilities = {
            textDocument = {
              semanticTokens = vim.NIL,
            },
          },
        },
      },
    },
  },
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      formatters = {
        ["markdownlint-cli2"] = {
          prepend_args = { "--config", markdownlint_config },
        },
      },
    },
  },
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = {
      linters = {
        ["markdownlint-cli2"] = {
          prepend_args = { "--config", markdownlint_config },
        },
      },
    },
  },
}
