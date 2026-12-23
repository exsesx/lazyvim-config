# ADR 0002: Jujutsu Workspace Integration and One-Shot Lite Mode

## Status

Accepted

## Context

Workspaces in this environment use Jujutsu (`.jj`), colocated with `.git`, alongside plain Git repos. Separately, Neovim is frequently invoked as `$EDITOR` for one-shot commits, shell command buffers, and AI CLI prompt editing where loading LSP, linting, DAP, gitsigns, and session plugins adds latency for zero benefit.

## Decisions

1. **Jujutsu root detection and event-driven watchers (`lua/config/options.lua`, `lua/config/jj.lua`)**
   - Set `vim.g.root_spec = { "lsp", { ".jj", ".git", "lua" }, "cwd" }` so LazyVim and Snacks detect `.jj` workspaces alongside `.git`.
   - Watch `.jj/repo/op_heads/heads` and `.jj/working_copy` with libuv `fs_event` handles. Once a root is watched, `BufEnter` skips polling `jj`; filesystem events refresh the statusline label, and `FocusGained` refreshes the label without mutating the working copy.
   - Run `jj util snapshot` only on `BufWritePost`, coalescing overlapping saves per workspace so rapid writes never drop a trailing snapshot and non-zero exits surface a warning.
   - Delegate Snacks Explorer git status to Snacks' native git backend for colocated `.jj`/`.git` workspaces rather than monkey-patching `snacks.explorer.git`.
   - Keep `pick_bookmarks` transform idempotent (Snacks invokes transforms twice), use `jj new <bookmark>` as default confirm so immutable bookmarks like `main` succeed, and bind `jj edit` to `<C-e>`.
   - Ship no Jujutsu TUI or client plugin. `jj.nvim` (interactive log, describe, squash, rebase, with a `codediff.nvim` backend) is the candidate to revisit once it reaches 1.0 or in-editor history editing becomes a regular need.

2. **One-shot lite mode (`lua/config/lazy.lua`, `lua/plugins/blink.lua`, `lua/config/jj.lua`)**
   - Enable `vim.g.lite_mode` when `NVIM_LITE` is set or when Neovim opens a single file matching a transient editor path (Git commit/merge/tag/rebase messages, `.jjdescription`, Fish/Zsh/Nushell command buffers, and Claude/Codex/Antigravity/Grok prompt buffers; see `lite_patterns` in `lua/config/lazy.lua`).
   - Skip LSP, Rust server extras (`crates.nvim`, `rustaceanvim`), Mason, DAP (`nvim-dap`, `nvim-dap-ui`, `nvim-dap-virtual-text`, `mason-nvim-dap.nvim`), `gitsigns`, `nvim-lint`, `todo-comments`, `treesitter-context`, `persistence`, `lazydev`, `bufferline`, and Jujutsu autocmds/watchers in lite mode.
   - Filter `lazydev` out of `blink.cmp` Lua completion sources when `vim.g.lite_mode` is set so editing Lua in lite mode never tries to load the skipped `lazydev` provider.
