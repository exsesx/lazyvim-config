# Neovim config

Personal LazyVim configuration for terminal Neovim and VS Code Neovim. Formatting
is manual by default: `<leader>cf` or `<leader>lf`, including visual selections.

## Requirements

- Neovim 0.13 or newer. The config uses 0.13 native multicursor, `vim._core.ui2`,
  `LspProgress` progress events, `scrolloffpad`, `autoread` filesystem watchers,
  `vim.lsp.foldtext`, native `statuscolumn`/`statusline`, and the bundled undo tree.
- Git and network access on the first launch. `lua/config/lazy.lua` bootstraps
  lazy.nvim, which installs LazyVim and the configured plugins.
- The tools required by the enabled languages in `lazyvim.json`. Mason handles
  supported tools; project-specific formatter and linter configuration still applies.
- Optional Swift tooling: `sourcekit-lsp` and `swift format` from the Swift
  toolchain, plus Xcode's `xcrun lldb-dap` for the configured debugger.
- Optional Bun on `PATH` to run TypeScript scratch buffers with Enter. The shortcut
  saves the scratch buffer before starting Bun and reports output asynchronously.
- Markdown linting expects `~/.markdownlint-cli2.yaml`. SQLFluff gets its dialect
  from external configuration, such as `~/.config/sqlfluff/setup.cfg`.
- VS Code use requires the vscode-neovim extension. File rename shortcuts reveal
  the active file in the Explorer and require it to belong to an open workspace.
  In multi-root workspaces, `<leader>xy` copies an absolute path so `<leader>xo`
  can reopen the right file even when several folders contain the same path.

## Where changes belong

`lua/config/options.lua` holds editor preferences. `colors/phase.lua` and
`lua/phase/` implement the local Phase Mocha (dark) and Phase Latte (light) theme.
`lua/config/statusline.lua` owns the native 0.13 statusline and `lua/config/jj.lua`
owns Jujutsu workspace watchers, explorer badges, and diff/bookmark pickers.
`lua/config/keymaps.lua` loads shared shortcuts, then selects the terminal or VS Code
mappings explicitly. Ordinary editing shortcuts stay under `lua/config/keymaps/`;
plugin shortcuts belong in their specs under `lua/plugins/`. Native multicursor helpers
live in `lua/config/keymaps/multicursor.lua` and load after LazyVim's defaults so
Escape clears active cursors before falling back.

Language extras live in `lazyvim.json`. Local language extensions, including
Swift, live in `lua/plugins/`. Clipboard references keep their copy/open rules in
`copy-utils.lua`; `:DiffClipboard` owns its scratch buffers and diff windows.

When adding a language:

1. Enable the LazyVim extra if available; otherwise add a small language spec.
2. Check the parser, language server, formatter, and any debugger commands.
3. Open a real project and verify attachment, completion, hover, diagnostics,
   formatting, and debugging if configured. Keep automatic formatting opt-in.

## Checks

From the configuration root, with Neovim and StyLua installed:

```sh
nvim --headless -u NONE -i NONE -n -l tests/run.lua
nvim --headless -u NONE -i NONE -n -l scripts/lint-comments.lua
stylua --check --color Never init.lua colors lua scripts tests
git --no-pager diff --check
```

The headless checks use temporary files and an in-memory clipboard. They exercise
key dispatch, selection ranges, clipboard comparisons, process completion, host
routing, and the bundled undo tree without loading the full configuration or
installing plugins. Plugin calls, external processes, and VS Code use stand-ins;
these checks do not verify the live VS Code interface or every language toolchain. After plugin upgrades, also check the affected workflows in
a normal editor session.

After plugin or parser updates, run the integration check with the normal config.
It compiles installed Tree-sitter queries, verifies the native multicursor
counter with Dial loaded, and checks that SQLFluff and markdownlint-cli2
report and clear diagnostics on unsaved edits.

```sh
nvim --headless -i NONE -n -c 'luafile tests/integration.lua'
```
