return {
  "nvim-mini/mini.move",
  event = false,
  keys = {
    { "<A-S-Left>", mode = "x", desc = "Move selection left" },
    { "<A-S-Right>", mode = "x", desc = "Move selection right" },
    { "<A-S-Down>", mode = { "n", "x" }, desc = "Move down" },
    { "<A-S-Up>", mode = { "n", "x" }, desc = "Move up" },
  },
  opts = {
    mappings = {
      left = "<A-S-Left>",
      right = "<A-S-Right>",
      down = "<A-S-Down>",
      up = "<A-S-Up>",

      line_down = "<A-S-Down>",
      line_up = "<A-S-Up>",
    },

    options = {
      reindent_linewise = true,
    },
  },
}
