# ADR 0004: Language Toolchains, Lazy-Loading Overrides, and Comment Linting

## Status

Accepted

## Context

This config targets terminal Neovim with Swift, TypeScript, Python, SQL, Rust, and Markdown tooling while minimizing eager plugin loading and keeping Lua source free of prose comments.

## Decisions

1. **Tooling and language server overrides (`lua/plugins/mason.lua`, `lua/plugins/perf.lua`, `lua/plugins/swift.lua`, `lua/plugins/typescript.lua`, `lua/config/autocmds/other.lua`)**
   - Set `servers.copilot.enabled = false` (`lua/plugins/mason.lua`) so `mason-lspconfig`'s `automatic_enable` does not start an installed Copilot server.
   - Disable `nvim-ts-autotag`'s `enable_rename` so Neovim's built-in `vim.lsp.linked_editing_range` owns tag renaming, and restrict `nvim-ts-autotag` to tag filetypes instead of `VeryLazy`.
   - Move `refactoring.nvim` (`event = false`, already key-triggered via `<leader>r*`), `mini.pairs` (`InsertEnter`/`CmdlineEnter`), and `ts-comments.nvim` (`LazyFile`) off `VeryLazy`.
   - Disable diagnostics on `.env` and `.env.*` buffers to suppress `bashls` false positives.
   - Configure Swift's `sourcekit` with `mason = false` (provided by Apple's Swift toolchain) and use `xcrun lldb-dap` instead of a generic LLVM adapter for Swift debugging.
   - Raise `vtsls`'s `typescript.tsserver.maxTsServerMemory` to `8192` MB (default `3072` MB OOMs on large Prisma 7 / NestJS workspaces) and filter LazyVim's global `typescript-svelte-plugin` and `@vue/typescript-plugin` in `before_init` so they only load in Svelte/Vue workspaces; `@astrojs/ts-plugin` follows the same rule.
   - Route TypeScript per project: `vtsls` is the default, and the native `tsc --lsp` server takes over only when the project root has TypeScript 7 or newer installed. Vue, Svelte, and Astro projects stay on `vtsls` because they need `tsserver` plugins. Override `cmd` and `root_dir` for `tsc` together: they share a binary cache that is lost when only one is replaced.
   - Run both `neotest-jest` and `neotest-vitest`; each adapter claims only its own projects.

2. **Zero-comment Lua policy (`scripts/lint-comments.lua`)**
   - Enforce zero prose comments across `init.lua`, `colors/`, `lua/`, `scripts/`, and `tests/` using Neovim's bundled Lua Tree-sitter parser (`(comment)` query). Only `---@...` LuaLS annotations and `-- stylua: ignore*` directives are exempt; non-obvious rationale lives in `docs/adr/`.
