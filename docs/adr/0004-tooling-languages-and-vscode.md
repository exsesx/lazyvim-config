# ADR 0004: Language Toolchains, Lazy-Loading Overrides, and VS Code Parity

## Status

Accepted

## Context

This config supports both terminal Neovim (with Swift, TypeScript, Python, SQL, Rust, and Markdown tooling) and the `vscode-neovim` extension, while minimizing eager plugin loading.

## Decisions

1. **Tooling and language server overrides (`lua/plugins/mason.lua`, `lua/plugins/perf.lua`, `lua/plugins/swift.lua`, `lua/config/autocmds/other.lua`)**
   - Exclude `copilot` from `mason-lspconfig`'s `automatic_enable` so installing the server does not auto-enable it.
   - Disable `nvim-ts-autotag`'s `enable_rename` so Neovim's built-in `vim.lsp.linked_editing_range` owns tag renaming, and restrict `nvim-ts-autotag` to tag filetypes instead of `VeryLazy`.
   - Move `refactoring.nvim` (`event = false`, already key-triggered via `<leader>r*`), `mini.pairs` (`InsertEnter`/`CmdlineEnter`), and `ts-comments.nvim` (`LazyFile`) off `VeryLazy`.
   - Disable diagnostics on `.env` and `.env.*` buffers to suppress `bashls` false positives.
   - Configure Swift's `sourcekit` with `mason = false` (provided by Apple's Swift toolchain) and use `xcrun lldb-dap` instead of a generic LLVM adapter for Swift debugging.

2. **VS Code Neovim parity (`lua/config/keymaps/vscode.lua`)**
   - Align single-command VS Code shortcuts with `~/.config/zed/keymap.json` where Zed has an equivalent, including `<leader>1`-`<leader>9` tab navigation and swapped `<leader>do`/`<leader>dO` debugger shortcuts matching `lua/plugins/dap.lua`.
   - Unmap Neovim's built-in `grr`/`grn`/`gra` defaults in VS Code mode so `gr` references fire immediately without waiting for `timeoutlen`.
   - Use `vscode.action` for visual formatting because it forwards the active visual range and restores selection automatically.
   - Mirror terminal `copy-utils.lua` clipboard reference formats in VS Code mode.
