local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  -- bootstrap lazy.nvim
  -- stylua: ignore
  vim.fn.system({ "git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", "--branch=stable", lazypath })
end

---@diagnostic disable-next-line: undefined-field
vim.opt.rtp:prepend(vim.env.LAZY or lazypath)

-- Lite mode: one-shot edits skip LSP, linting, git signs, and session plugins.
-- It is on when NVIM_LITE is set or Neovim opens exactly one file matching these paths.
local one_shot_files = {
  "/COMMIT_EDITMSG$", -- git commit
  "/MERGE_MSG$", -- git merge
  "/TAG_EDITMSG$", -- git tag -a
  "/git%-rebase%-todo$", -- git rebase -i
  "%.jjdescription$", -- jj describe/commit/split: $TMPDIR/editor-XXXXXX.jjdescription
  "/fish%.%w+/command%-line%.fish$", -- fish edit_command_buffer: $TMPDIR/fish.XXXXXX/command-line.fish
  "^/tmp/zsh%w%w%w%w%w%w%.zsh$", -- zsh edit-command-line: $TMPPREFIX (/tmp/zsh) + XXXXXX + .zsh
  "/%x+%-%x+%-%x+%-%x+%-%x+%.nu$", -- Nushell buffer_editor: $TMPDIR/<uuid>.nu
  "/claude%-prompt%-[%x%-]+%.md$", -- Claude Code Ctrl+G: /tmp/claude-host-<uid>/claude-prompt-<uuid>.md
  "/%.codex[^/]*/editor/%.tmp%w+%.md$", -- Codex Ctrl+G: $CODEX_HOME/editor/.tmpXXXXXX.md
  "/jetski%-prompt%-%d+%.txt$", -- Antigravity Ctrl+G: $TMPDIR/jetski-prompt-<digits>.txt
  "/grok%-prompt%-[%x%-]+%.md$", -- Grok Ctrl+G: $TMPDIR/grok-prompt-<uuid>.md
}

local function is_one_shot_edit()
  if vim.fn.argc() ~= 1 then
    return false
  end

  local path = vim.fn.fnamemodify(vim.fn.argv(0), ":p")
  for _, pattern in ipairs(one_shot_files) do
    if path:find(pattern) then
      return true
    end
  end

  return false
end

local lite = vim.env.NVIM_LITE ~= nil or is_one_shot_edit()
vim.g.lite_mode = lite -- inspect with :lua print(vim.g.lite_mode)

local lite_skip = {
  ["nvim-lspconfig"] = true,
  -- The Rust extra also starts language servers independently of nvim-lspconfig.
  ["crates.nvim"] = true,
  ["rustaceanvim"] = true,
  ["mason.nvim"] = true,
  ["mason-lspconfig.nvim"] = true,
  ["gitsigns.nvim"] = true,
  ["nvim-lint"] = true,
  ["todo-comments.nvim"] = true,
  ["nvim-treesitter-context"] = true,
  ["persistence.nvim"] = true,
  ["lazydev.nvim"] = true,
  ["bufferline.nvim"] = true,
}

require("lazy").setup({
  spec = {
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },
    { import = "plugins" },
  },
  defaults = {
    lazy = true,
    version = false, -- always use the latest git commit
    cond = lite and function(plugin)
      return not lite_skip[plugin.name]
    end or nil,
  },
  ui = {
    border = "rounded",
    size = {
      width = 0.8,
      height = 0.8,
    },
  },
  install = { colorscheme = { "catppuccin" } },
  concurrency = 16,
  checker = { enabled = false, notify = false },
  change_detection = {
    enabled = false,
    notify = false,
  },
  performance = {
    rtp = {
      disabled_plugins = {
        "gzip",
        -- "matchit",
        -- "matchparen",
        "rplugin",
        "spellfile",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zip",
      },
    },
  },
})
