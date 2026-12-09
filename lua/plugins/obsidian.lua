local vault = vim.fn.expand("~")
  .. "/Library/Mobile Documents/iCloud~md~obsidian/Documents/Personal"

return {
  "obsidian-nvim/obsidian.nvim",
  version = "*",
  cmd = "Obsidian",
  event = {
    "BufReadPre " .. vault .. "/*.md",
    "BufNewFile " .. vault .. "/*.md",
    "BufReadPre " .. vault .. "/**/*.md",
    "BufNewFile " .. vault .. "/**/*.md",
  },
  ---@module "obsidian"
  ---@type obsidian.config
  opts = {
    legacy_commands = false,
    workspaces = {
      {
        name = "personal",
        path = vault,
      },
    },
    frontmatter = {
      enabled = false,
    },
    picker = {
      name = "snacks.picker",
    },
    ui = {
      enable = false,
    },
  },
}
