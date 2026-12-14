# ADR 0002: Jujutsu Workspace Integration and One-Shot Lite Mode

## Status

Accepted

## Context

Workspaces in this environment use Jujutsu (`.jj`), often colocated with `.git`, alongside plain Git repos. Separately, Neovim is frequently invoked as `$EDITOR` for one-shot commits, shell command buffers, and AI CLI prompt editing where loading LSP, linting, gitsigns, and session plugins adds latency for zero benefit.

## Decisions

1. **Jujutsu root detection and event-driven watchers (`lua/config/options.lua`, `lua/config/jj.lua`)**
   - Set `vim.g.root_spec = { "lsp", { ".jj", ".git", "lua" }, "cwd" }` so LazyVim and Snacks detect `.jj` workspaces alongside `.git`.
   - Watch `.jj/repo/op_heads/heads` and `.jj/working_copy` with libuv `fs_event` handles. Once a root is watched, `BufEnter` skips polling `jj`; filesystem events plus debounced `jj util snapshot` on `BufWritePost`/`FocusGained` drive updates.
   - In colocated workspaces (`.jj` and `.git` both present), delegate Snacks Explorer git status to Snacks' native git backend so live working-tree status, untracked files, and `.gitignore`d directories stay accurate. In non-colocated `.jj` workspaces, inject `.jj` as `!!` before `Git._update` to prevent redundant `picker:find()` refreshes.
   - Keep `pick_bookmarks` transform idempotent (Snacks invokes transforms twice), use `jj new <bookmark>` as default confirm so immutable bookmarks like `main` succeed, and bind `jj edit` to `<C-e>`.

2. **One-shot lite mode (`lua/config/lazy.lua`, `lua/config/jj.lua`)**
   - Enable `vim.g.lite_mode` when `NVIM_LITE` is set or when Neovim opens exactly one file matching a known transient editor path:
     - `/COMMIT_EDITMSG$`, `/MERGE_MSG$`, `/TAG_EDITMSG$`, `/git%-rebase%-todo$`: Git commit, merge, tag, and interactive rebase editors
     - `%.jjdescription$`: Jujutsu describe/commit/split (`$TMPDIR/editor-XXXXXX.jjdescription`)
     - `/fish%.%w+/command%-line%.fish$`: Fish `edit_command_buffer`
     - `^/tmp/zsh%w%w%w%w%w%w%.zsh$`: Zsh `edit-command-line`
     - `/%x+%-%x+%-%x+%-%x+%-%x+%.nu$`: Nushell `buffer_editor`
     - `/claude%-prompt%-[%x%-]+%.md$`: Claude Code `Ctrl+G`
     - `/%.codex[^/]*/editor/%.tmp%w+%.md$`: Codex `Ctrl+G`
     - `/jetski%-prompt%-%d+%.txt$`: Antigravity `Ctrl+G`
     - `/grok%-prompt%-[%x%-]+%.md$`: Grok `Ctrl+G`
   - Skip `nvim-lspconfig`, `crates.nvim`, `rustaceanvim` (Rust extras start language servers independently of `nvim-lspconfig`), `mason`, `gitsigns`, `nvim-lint`, `todo-comments`, `treesitter-context`, `persistence`, `lazydev`, `bufferline`, and Jujutsu autocmds/watchers in lite mode.
