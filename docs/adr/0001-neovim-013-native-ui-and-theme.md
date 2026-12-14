# ADR 0001: Neovim 0.13 Native UI, 120 Hz Smoothness, and Phase Theme

## Status

Accepted

## Context

LazyVim ships `catppuccin/nvim`, `tokyonight.nvim`, `lualine.nvim`, `noice.nvim`, `nui.nvim`, and `snacks.statuscolumn` by default. On Neovim 0.13 running inside Rex on a 120 Hz ProMotion display (8.33 ms frame budget), those plugins add startup cost, polling timers, 60 Hz animation stutter, and highlight overrides that fight Rex's Phase Mocha and Phase Latte terminal palettes.

## Decisions

1. **Local Phase colorscheme (`colors/phase.lua`, `lua/phase/`)**
   - Disable `catppuccin/nvim` and `tokyonight.nvim`.
   - Anchor Phase Mocha (dark, default) to Rex's terminal colors: background `#121315`, selection `#3A3D43`, ANSI black `#444850`, bright black `#575D66`, white `#C7CDD5`, and text `#E0E6EC`, paired with Catppuccin Mocha accents.
   - Anchor Phase Latte (light) to `#EEF0F3` background with accents darkened along hue to 5:1 contrast, ANSI black `#4A515D`, bright black `#636C7A`, and bright white `#BEC4CC`.
   - Keep transparent backgrounds on `Normal`, floats, borders, and Neogit diff surfaces.
   - Map `MCursor` (secondary multicursors) to indexed terminal color 8 (Bright Black) so cursor visibility follows the terminal palette.
   - Define highlight groups only for active plugins so theme load stays sub-millisecond.

2. **Native 0.13 statusline and statuscolumn (`lua/config/statusline.lua`, `lua/config/options.lua`)**
   - Disable `lualine.nvim`; install the native statusline in `lua/config/options.lua` (not `config.autocmds`) so `nvim` launched with `argc() == 0` never flashes Neovim's default statusline on frame 1.
   - Bypass `snacks.statuscolumn`'s 50 ms timer and FFI overhead with `vim.opt.statuscolumn = "%s%=%l "`, disable `relativenumber`, and cap legacy regex syntax with `synmaxcol = 300`.

3. **Native 0.13 `vim._core.ui2`, LSP progress, and deferred LSP features**
   - Disable `noice.nvim` and `nui.nvim`; enable `vim._core.ui2` with `msg.targets = "msg"`, `messagesopt` (`timeout:4000`, `pager:<CR>`), `shortmess+=u`, and `pumborder = "rounded"`.
   - Bridge `LspProgress` into `vim.api.nvim_echo(..., { kind = "progress" })` (throttled to 100 ms per client+token) to drive `ui2` progress, `vim.ui.progress_status()`, and terminal OSC 9;4.
   - Defer `vim.lsp.document_color` and `vim.lsp.linked_editing_range` until the first `LspAttach` so `vim.lsp` is not eagerly loaded at startup.
   - Disable built-in `nvim_dir_plugin` (`loaded_nvim_dir_plugin = 1`) and `netrwPlugin` so `snacks.explorer` handles directory buffers without a double-trigger race on `nvim .`.

4. **120 Hz frame budget and editing defaults**
   - Disable `vim.g.snacks_animate` and `snacks.scroll` because 60 Hz Lua timer animations judder on 120 Hz displays.
   - Restrict `snacks.words.modes` to `{ "n", "c" }` to avoid extmark scans and `documentHighlight` LSP traffic during insert mode.
   - Use fractional `snacks.notifier.width = { min = 32, max = 0.6 }` so notifications adapt dynamically when panes resize.
   - Strip `c`, `r`, and `o` from `formatoptions` in a `FileType` autocmd (which runs after ftplugins) so newlines never auto-insert comment leaders.
