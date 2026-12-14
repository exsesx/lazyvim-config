return {
  {
    "kylechui/nvim-surround",
    event = false,
    keys = {
      { "ys", mode = "n", desc = "Add surround" },
      { "yss", mode = "n", desc = "Add surround to line" },
      { "yS", mode = "n", desc = "Add surround on new lines" },
      { "ySS", mode = "n", desc = "Add surround to line on new lines" },
      { "ds", mode = "n", desc = "Delete surround" },
      { "cs", mode = "n", desc = "Change surround" },
      { "cS", mode = "n", desc = "Change surround on new lines" },
      { "S", mode = "x", desc = "Add surround to selection" },
      { "gS", mode = "x", desc = "Add surround to selection on new lines" },
      { "<C-g>s", mode = "i", desc = "Add surround" },
      { "<C-g>S", mode = "i", desc = "Add surround on new lines" },
    },
    config = true,
    vscode = true,
  },
}
