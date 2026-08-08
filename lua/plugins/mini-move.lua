return {
  "nvim-mini/mini.move",
  opts = {
    mappings = {
      -- Move visual selection in Visual mode. Defaults are Alt (Meta) + hjkl.
      left = "<A-S-Left>",
      right = "<A-S-Right>",
      down = "<A-S-Down>",
      up = "<A-S-Up>",

      -- Move current line in Normal mode
      line_down = "<A-S-Down>",
      line_up = "<A-S-Up>",
    },

    -- Options which control moving behavior
    options = {
      -- Automatically reindent selection during linewise vertical move
      reindent_linewise = true,
    },
  },
}
