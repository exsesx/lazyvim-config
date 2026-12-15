return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    opts = {
      anti_conceal = {
        enabled = false,
      },
      win_options = {
        concealcursor = {
          rendered = "nc",
        },
      },
      sign = {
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
        language_border = " ",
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
        cell = "trimmed",
      },
      quote = {
        icon = "▎",
      },
      completions = {
        blink = {
          enabled = true,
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
          prepend_args = {
            "--config",
            os.getenv("HOME") .. "/.markdownlint-cli2.yaml",
          },
        },
      },
    },
  },
}
