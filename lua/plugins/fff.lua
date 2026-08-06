return {
  "dmtrKovalenko/fff.nvim",
  build = "cargo build --release --package fff-nvim",
  opts = {
    -- debug = {
    --   enabled = true,
    --   show_scores = true,
    -- },
  },
  lazy = false,
  keys = {
    {
      "<leader>Ff",
      function()
        require("fff").find_files()
      end,
      desc = "FFFind files",
    },
    {
      "<leader>Fg",
      function()
        require("fff").live_grep()
      end,
      desc = "LiFFFe grep",
    },
    {
      "<leader>Fz",
      function()
        require("fff").live_grep({ grep = { modes = { "fuzzy", "plain" } } })
      end,
      desc = "Live fffuzy grep",
    },
    {
      "<leader>Fw",
      function()
        require("fff").live_grep_under_cursor()
      end,
      mode = { "n", "x" },
      desc = "Search current word / selection",
    },
  },
}
