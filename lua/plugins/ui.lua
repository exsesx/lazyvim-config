-- https://www.lazyvim.org/plugins/colorscheme

---@module "catppuccin"

-- Use the plugin instead of Neovim's bundled Catppuccin theme.
local colorscheme = "catppuccin-nvim"
local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")

local jj_cache = {}
local jj_inflight = {}
local jj_template =
  'change_id.shortest(4) ++ if(bookmarks, " " ++ bookmarks.join(",")) ++ if(empty, "", "*")'

local function refresh_jj(root)
  if not root or jj_inflight[root] or vim.fn.executable("jj") ~= 1 then
    return
  end

  jj_inflight[root] = true
  vim.system(
    { "jj", "--ignore-working-copy", "log", "-r", "@", "--no-graph", "-T", jj_template },
    { cwd = root, text = true },
    vim.schedule_wrap(function(result)
      jj_inflight[root] = nil
      local label = ""
      if result.code == 0 then
        local out = vim.trim(result.stdout or "")
        if out ~= "" then
          label = "󱗆 " .. out
        end
      end
      if jj_cache[root] ~= label then
        jj_cache[root] = label
        vim.cmd.redrawstatus()
      end
    end)
  )
end

local function jj_label()
  local root = vim.b.jj_root
  if root == nil then
    root = vim.fs.root(0, ".jj") or false
    vim.b.jj_root = root
  end
  if not root then
    return ""
  end
  if jj_cache[root] == nil then
    refresh_jj(root)
    return ""
  end
  return jj_cache[root]
end

local jj_events = { "BufEnter", "BufFilePost", "FocusGained", "DirChanged", "BufWritePost" }
vim.api.nvim_create_autocmd(jj_events, {
  group = vim.api.nvim_create_augroup("NvimJjStatus", { clear = true }),
  callback = function(args)
    -- Skip pickers, previews, floats and terminals: only file buffers show the jj badge.
    if vim.bo[args.buf].buftype ~= "" then
      return
    end

    if args.event == "DirChanged" or args.event == "BufFilePost" then
      vim.b[args.buf].jj_root = nil
    end

    -- :saveas also renames the alternate buffer. Refresh it when it becomes active.
    if args.event == "BufFilePost" and args.buf ~= vim.api.nvim_get_current_buf() then
      return
    end

    local root = vim.b[args.buf].jj_root
    if root == nil then
      root = vim.fs.root(args.buf, ".jj") or false
      vim.b[args.buf].jj_root = root
    end

    if root then
      refresh_jj(root)
    end
  end,
})

local function is_wide()
  return vim.o.columns >= 80
end

local function is_medium()
  return vim.o.columns >= 65
end

local function wrap_cond(component, predicate)
  if type(component) == "string" then
    return { component, cond = predicate }
  end
  if type(component) == "function" then
    return { component, cond = predicate }
  end
  if type(component) == "table" then
    local prev = component.cond
    component.cond = function(...)
      if not predicate() then
        return false
      end
      return prev == nil or prev(...)
    end
  end
  return component
end

return {
  { "folke/tokyonight.nvim", enabled = false },

  {
    "nvim-treesitter/nvim-treesitter-context",
    optional = true,
    opts = {
      max_lines = 2,
      min_window_height = 20,
    },
  },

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
            fmt = function(str)
              return vim.o.columns < 90 and str:sub(1, 1) or str
            end,
            separator = { left = "" },
            padding = { left = 0, right = 1 },
          },
        },
        lualine_b = {
          {
            jj_label,
            fmt = function(str)
              if vim.o.columns < 75 then
                -- Keep only the icon + short change ID on very narrow panes.
                return str:match("^(%S+%s+%S+)") or str
              end
              return str
            end,
            cond = function()
              return jj_label() ~= ""
            end,
          },
          {
            "branch",
            fmt = function(str)
              if vim.o.columns < 90 and #str > 16 then
                return str:sub(1, 15) .. "…"
              end
              return str
            end,
            cond = function()
              return jj_label() == ""
            end,
          },
        },
        -- https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/plugins/ui.lua#L129
        lualine_y = {
          {
            function()
              local count = #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, {})
              if count == 0 then
                return ""
              end
              return string.format("MC %d%s", count + 1, vim.o.follow and "=" or "")
            end,
            cond = function()
              return #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, {}) > 0
            end,
          },
          {
            function()
              return "󰐃"
            end,
            cond = function()
              return vim.wo.winpinned
            end,
          },
          {
            "progress",
            cond = is_medium,
          },
        },
        lualine_z = {
          {
            "location",
            separator = { right = "" },
            padding = { left = 1, right = 0 },
          },
        },
      })

      -- Hide root_dir on narrow panes. The trouble symbols component is off via vim.g.trouble_lualine.
      if opts.sections.lualine_c and #opts.sections.lualine_c > 0 then
        opts.sections.lualine_c[1] = wrap_cond(opts.sections.lualine_c[1], is_wide)
      end

      -- Hide git diff counts on narrow panes to preserve filename & diagnostics space.
      if opts.sections.lualine_x then
        for i, comp in ipairs(opts.sections.lualine_x) do
          if comp == "diff" or (type(comp) == "table" and comp[1] == "diff") then
            opts.sections.lualine_x[i] = wrap_cond(comp, is_wide)
          end
        end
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
      auto_integrations = false,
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
      -- against the background, matching Rex's ANSI colors. Its neutral ramp
      -- follows Rex's cool grays (black #4A515D, bright black #636C7A, bright
      -- white #BEC4CC), with contrast against the background noted per step.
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

          text = "#252A32", -- 12.6:1
          subtext1 = "#3B414B", -- 9.0:1
          subtext0 = "#4A515D", -- 7.0:1
          overlay2 = "#636C7A", -- 4.6:1, comments
          overlay1 = "#717A87", -- 3.8:1
          overlay0 = "#808995", -- 3.1:1, non-text and inlay hints
          surface2 = "#9299A4", -- 2.5:1
          surface1 = "#A3AAB4", -- 2.0:1, line numbers and separators
          surface0 = "#BEC4CC", -- 1.5:1, indent guides
          base = "#EEF0F3",
          mantle = "#EEF0F3",
          crust = "#EEF0F3",
        },
      },
      -- Match Rex's Phase Mocha and Phase Latte selections, keeping syntax colors.
      highlight_overrides = {
        mocha = function(mocha)
          return {
            Visual = { bg = mocha.surface0 },
          }
        end,

        latte = {
          Visual = { bg = "#ADB8C6" },
          -- Catppuccin derives it from mantle, which now matches the background.
          CursorLine = { bg = "#D9DEE5" },
        },
      },
      integrations = {
        blink_cmp = {
          style = "bordered",
        },
        dadbod_ui = true,
        dap = true,
        dap_ui = true,
        diffview = true,
        flash = true,
        gitsigns = true,
        grug_far = true,
        harpoon = true,
        lsp_trouble = true,
        mason = true,
        mini = true,
        neogit = true,
        neotest = true,
        neotree = true,
        noice = true,
        nvim_surround = true,
        render_markdown = true,
        snacks = {
          enabled = true,
        },
        treesitter_context = true,
        which_key = true,
      },
      ---@type CtpHighlightOverrideFn
      custom_highlights = function(colors)
        return {
          -- Use the terminal's Bright Black for secondary cursors.
          MCursor = { ctermbg = 8, bg_indexed = true },
          VisualNOS = { link = "Visual" },

          ["@comment.note"] = { link = "TodoFgNote" },
          ["@comment.warning"] = { link = "TodoFgWarn" },
          ["@comment.todo"] = { link = "TodoFgTODO" },
          ["@comment.error"] = { link = "TodoFgFIX" },

          -- Keep the cmdline icon non-italic.
          NoiceCmdlineIcon = { fg = colors.sky, style = {} },

          -- NOTE: Neogit integration (https://github.com/catppuccin/nvim/blob/c1fcef5d7a6e8dd28392c3b04150b9c42b84a40e/lua/catppuccin/groups/integrations/neogit.lua)
          -- Catppuccin only sets a background for these, so give them a foreground to keep
          -- the groups defined; Neogit would otherwise apply its solid default.
          NeogitDiffContext = {
            fg = colors.text,
            bg = colors.none,
          },
          NeogitDiffContextHighlight = {
            fg = colors.text,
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
