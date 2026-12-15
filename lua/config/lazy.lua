local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  -- stylua: ignore
  vim.fn.system({ "git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", "--branch=stable", lazypath })
end

---@diagnostic disable-next-line: undefined-field
vim.opt.rtp:prepend(vim.env.LAZY or lazypath)

local git_one_shot_files = {
  "/%.git/COMMIT_EDITMSG$",
  "/%.git/MERGE_MSG$",
  "/%.git/TAG_EDITMSG$",
  "/%.git/EDIT_DESCRIPTION$",
  "/%.git/NOTES_EDITMSG$",
  "/%.git/PULLREQ_EDITMSG$",
  "/%.git/addp%-hunk%-edit%.diff$",
  "/%.git/.-/COMMIT_EDITMSG$",
  "/%.git/.-/MERGE_MSG$",
  "/%.git/.-/TAG_EDITMSG$",
  "/%.git/.-/git%-rebase%-todo$",
}

local temp_one_shot_files = {
  "%.jjdescription$",
  "/fish%.%w+/command%-line%.fish$",
  "/zsh%w%w%w%w%w%w%.zsh$",
  "/%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x%.nu$",
  "/claude%-prompt%-[%x%-]+%.md$",
  "/jetski%-prompt%-%d+%.txt$",
  "/grok%-prompt%-[%x%-]+%.md$",
}

local function is_temp_path(path)
  local roots = { "/tmp/", "/private/tmp/", "/var/folders/", "/private/var/folders/" }
  local tmpdir = vim.env.TMPDIR
  if tmpdir and tmpdir ~= "" then
    local norm = vim.fs.normalize(tmpdir)
    if norm:sub(-1) ~= "/" then
      norm = norm .. "/"
    end
    roots[#roots + 1] = norm
  end

  for _, prefix in ipairs(roots) do
    if vim.startswith(path, prefix) then
      return true
    end
  end

  return false
end

local function is_codex_prompt(path)
  local codex_home = vim.env.CODEX_HOME
  if not codex_home or codex_home == "" then
    local home = vim.env.HOME or ""
    codex_home = home ~= "" and (home .. "/.codex") or ""
  end

  if codex_home == "" then
    return false
  end

  local editor_dir = vim.fs.normalize(codex_home .. "/editor") .. "/"
  if not vim.startswith(path, editor_dir) then
    return false
  end

  return path:sub(#editor_dir + 1):match("^%.tmp%w+%.md$") ~= nil
end

local function is_one_shot_edit()
  if vim.fn.argc() ~= 1 then
    return false
  end

  local path = vim.fs.normalize(vim.fn.fnamemodify(tostring(vim.fn.argv(0)), ":p"))
  for _, pattern in ipairs(git_one_shot_files) do
    if path:find(pattern) then
      return true
    end
  end

  if is_codex_prompt(path) then
    return true
  end

  if is_temp_path(path) then
    for _, pattern in ipairs(temp_one_shot_files) do
      if path:find(pattern) then
        return true
      end
    end
  end

  return false
end

local env_lite = vim.env.NVIM_LITE
local lite
if env_lite == "0" or env_lite == "false" then
  lite = false
elseif env_lite ~= nil and env_lite ~= "" then
  lite = true
else
  lite = is_one_shot_edit()
end
vim.g.lite_mode = lite

local lite_skip = {
  ["nvim-lspconfig"] = true,
  ["crates.nvim"] = true,
  ["rustaceanvim"] = true,
  ["mason.nvim"] = true,
  ["mason-lspconfig.nvim"] = true,
  ["mason-nvim-dap.nvim"] = true,
  ["nvim-dap"] = true,
  ["nvim-dap-ui"] = true,
  ["nvim-dap-virtual-text"] = true,
  ["gitsigns.nvim"] = true,
  ["nvim-lint"] = true,
  ["todo-comments.nvim"] = true,
  ["nvim-treesitter-context"] = true,
  ["persistence.nvim"] = true,
  ["lazydev.nvim"] = true,
  ["bufferline.nvim"] = true,
  ["render-markdown.nvim"] = true,
  ["nvim-ts-autotag"] = true,
}

require("lazy").setup({
  spec = {
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },
    { import = "plugins" },
  },
  defaults = {
    lazy = true,
    version = false,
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
  install = { colorscheme = { "phase" } },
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
        "netrwPlugin",
        "rplugin",
        "tarPlugin",
        "tutor",
        "zip",
      },
    },
  },
})
