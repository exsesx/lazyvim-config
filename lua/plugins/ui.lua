-- https://www.lazyvim.org/plugins/colorscheme

---@module "catppuccin"

-- Use the plugin instead of Neovim's bundled Catppuccin theme.
local colorscheme = "catppuccin-nvim"

return {
  { "folke/tokyonight.nvim", enabled = false },

  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options = vim.tbl_deep_extend("force", opts.options or {}, {
        section_separators = { left = " ", right = " " },
        component_separators = "",
        theme = colorscheme,
      })

      opts.sections = vim.tbl_deep_extend("force", opts.sections or {}, {
        lualine_a = {
          {
            "mode",
            separator = { left = "" },
            padding = { left = 0, right = 1 },
          },
        },
        -- https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/plugins/ui.lua#L129
        lualine_y = {
          {
            "filetype",
            colored = true,
            icon_only = true,
            separator = "",
            padding = { left = 1, right = 0 },
            icon = { align = "left" },
          },
          { "filename" },
          { "progress" },
        },
        lualine_z = {
          {
            "location",
            separator = { right = "" },
            padding = { left = 1, right = 0 },
          },
        },
      })

      -- Remove the final lualine_c component to save space.
      if #opts.sections.lualine_c > 0 then
        table.remove(opts.sections.lualine_c, #opts.sections.lualine_c)
      end

      -- Replace "neo-tree" string extension with custom table to apply separators
      for i, ext in ipairs(opts.extensions or {}) do
        if ext == "neo-tree" then
          local neo_tree_ext = require("lualine.extensions.neo-tree")

          opts.extensions[i] = {
            sections = {
              lualine_a = {
                {
                  neo_tree_ext.sections.lualine_a[1],
                  separator = { left = "" },
                  padding = { left = 0, right = 1 },
                },
              },
            },
            filetypes = neo_tree_ext.filetypes,
          }

          break
        end
      end

      return opts
    end,
  },

  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = colorscheme,
    },
  },

  {
    "folke/todo-comments.nvim",
    opts = {
      highlight = {
        before = "", -- "fg" or "bg" or empty
        keyword = "fg", -- "fg", "bg", "wide", "wide_bg", "wide_fg" or empty. (wide and wide_bg is the same as bg, but will also highlight surrounding characters, wide_fg acts accordingly but with fg)
        after = "fg", -- "fg" or "bg" or empty
      },
    },
  },

  {
    "catppuccin/nvim",
    lazy = false,
    priority = 1000,
    name = "catppuccin",
    opts = {
      flavour = "auto",
      background = {
        dark = "mocha",
        light = "latte",
      },
      transparent_background = true,
      no_bold = true,
      no_italic = true,
      -- Phase themes use neutral text and backgrounds. Panels use the terminal
      -- background, so they blend in like the rest. Phase Mocha keeps
      -- Catppuccin's accents; Phase Latte darkens each along its hue to 5:1
      -- against the background, matching Rex's ANSI colors.
      color_overrides = {
        mocha = {
          text = "#E0E6EC",
          base = "#121315",
          mantle = "#121315",
          crust = "#121315",
          surface0 = "#3A3D43",
        },

        latte = {
          rosewater = "#9C5141",
          flamingo = "#A7484A",
          pink = "#A9398E",
          mauve = "#8433EA",
          red = "#CC0536",
          maroon = "#C62139",
          peach = "#B14304",
          yellow = "#915905",
          green = "#1F7603",
          teal = "#047177",
          sky = "#046D99",
          sapphire = "#047081",
          blue = "#115AE8",
          lavender = "#4C5ACC",

          text = "#252A32",
          base = "#EEF0F3",
          mantle = "#EEF0F3",
          crust = "#EEF0F3",
        },
      },
      -- Match Rex's Phase Mocha and Phase Latte selections, keeping syntax colors.
      highlight_overrides = {
        mocha = {
          Visual = { bg = "#3A3D43" },
        },

        latte = {
          Visual = { bg = "#ADB8C6" },
          -- Catppuccin derives it from mantle, which now matches the background.
          CursorLine = { bg = "#D9DEE5" },
        },
      },
      integrations = {
        neogit = true,
        diffview = true,
        harpoon = true,
        nvim_surround = true,
        blink_cmp = {
          style = "bordered",
        },
        snacks = {
          enabled = true,
        },
      },
      ---@type CtpHighlightOverrideFn
      custom_highlights = function(colors)
        return {
          VisualNOS = { link = "Visual" },

          ["@comment.note"] = { link = "TodoFgNote" },
          ["@comment.warning"] = { link = "TodoFgWarn" },
          ["@comment.todo"] = { link = "TodoFgTODO" },
          ["@comment.error"] = { link = "TodoFgFIX" },

          -- Keep the cmdline icon non-italic.
          NoiceCmdlineIcon = { fg = colors.sky, style = {} },

          -- NOTE: Neogit integration (https://github.com/catppuccin/nvim/blob/c1fcef5d7a6e8dd28392c3b04150b9c42b84a40e/lua/catppuccin/groups/integrations/neogit.lua)
          NeogitDiffContext = {
            bg = colors.none,
          },
          NeogitDiffContextHighlight = {
            bg = colors.none,
          },
          NeogitDiffContextCursor = {
            link = "CursorLine",
          },
          NeogitDiffDelete = {
            bg = colors.none,
          },
          NeogitDiffDeleteHighlight = {
            bg = colors.none,
          },
          NeogitDiffDeleteCursor = {
            link = "CursorLine",
          },
          NeogitDiffAdd = {
            bg = colors.none,
          },
          NeogitDiffAddHighlight = {
            bg = colors.none,
          },
          NeogitDiffAddCursor = {
            link = "CursorLine",
          },
          NeogitDiffHeader = {
            bg = colors.none,
          },
          NeogitDiffHeaderHighlight = {
            bg = colors.none,
          },
          NeogitDiffHunkHeader = {
            bg = colors.none,
          },
          NeogitDiffHunkHeaderHighlight = {
            bg = colors.none,
          },

          NormalFloat = {
            bg = colors.none,
          },
          NeoTreeCursorLine = { bg = colors.surface0 },
          FloatBorder = {
            bg = colors.none,
          },
          FloatTitle = {
            bg = colors.none,
          },

          TreesitterContextBottom = {
            sp = colors.base,
          },

          MatchParen = {
            bg = colors.none,
            fg = colors.peach,
            style = { "bold" },
          },

          -- nvim-surround
          NvimSurroundHighlight = { sp = colors.blue },
        }
      end,
    },
  },
}
