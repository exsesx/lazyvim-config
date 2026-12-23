# ADR 0003: Keymap Conflict Ownership, Native Multicursor, and Pane Thresholds

## Status

Accepted

## Context

LazyVim extras define lazy-loaded keymaps that reinstall themselves when their plugin loads, and several plugin defaults collide with Neovim 0.13's native multicursor motions and built-in textobjects.

## Decisions

1. **Disable conflicting LazyVim keys at plugin specs (`lua/plugins/keys.lua`)**
   - Remove `dial.nvim`'s `<C-x>` in `{ "n", "v" }` and `g<C-a>` in `{ "n", "x" }` so loading Dial never overwrites terminal multicursor mappings (`lua/config/keymaps/multicursor.lua` dispatches to Dial when no extra cursors are active).
   - Remove `]C` and `[C` from `nvim-treesitter-textobjects` `goto_next_end`/`goto_previous_end` so Neovim 0.13's native multicursor motions stay free.
   - Disable `nvim-dap-ui`'s visual `<leader>de` so `<leader>d` stays non-yanking visual delete (`"_d`) without waiting on `timeoutlen`, keeping normal-mode Eval intact.
   - Disable `snacks.nvim`'s `<leader>gd` so `<leader>gdd`/`<leader>gdf`/`<leader>gdo` own `codediff.nvim` while `<leader>fd` owns the diff hunks picker.

2. **Prefix and native textobject hygiene (`lua/config/keymaps/`, `lua/plugins/mini-ai.lua`, `lua/plugins/flash.lua`, `lua/plugins/snacks.lua`)**
   - Delete LazyVim's plain `<leader>l` map in `muscle-memory.lua` so `<leader>ll` and `<leader>le` fire immediately without waiting for `timeoutlen`.
   - Remap `mini.ai` next/last to `aN`/`iN`/`aL`/`iL` so Neovim 0.13's native `an`/`in` (Treesitter/LSP selection) and `al`/`il` (whole buffer / inner line) remain unshadowed without emptying LazyVim's which-key prefixes.
   - Set `flash.nvim` `event = false` (char mode `f`/`t`/`F`/`T` is disabled so key triggers suffice), disable `S` to preserve built-in `S`, and disable `s` inside Snacks Explorer so it cannot jump out of the sidebar accidentally.
   - Keep `gitsigns.nvim`'s LazyVim range-aware stage/reset mappings while adding normal-mode `<leader>ghu` toggle.

3. **Native multicursor and cmdline ergonomics (`lua/config/keymaps/multicursor.lua`, `lua/config/keymaps/other.lua`, `lua/plugins/blink.lua`)**
   - Do not use `expand("<cword>")` for multicursor word lookup because `<cword>` looks ahead across leading indentation; inspect the active line at the cursor column instead.
   - Prefix both visual and word multicursor patterns with `\C` so directional `searchpos()` (`<C-n>`) and `matchbufline()` (`g<C-n>`) always agree on exact case under `ignorecase` + `smartcase`.
   - Use directional `searchpos()` in `match_step` instead of scanning the full buffer with `matchbufline()` so `<C-n>` stays well under the 8.33 ms 120 Hz frame budget on large files.
   - Map `<M-BS>` and `<C-BS>` to `<C-w>` and `<D-BS>` to non-recursive `<C-u>` in cmdline mode so word and line deletion remain reachable while `blink.cmp` uses `<C-u>`/`<C-d>` for half-page completion menu navigation.

4. **Narrow-pane layout thresholds and Snacks Explorer workflow (`lua/plugins/codediff.lua`, `lua/plugins/dap.lua`, `lua/plugins/blink.lua`, `lua/plugins/snacks.lua`)**
   - Use `codediff.nvim`'s inline layout and move its file panel to the bottom below 100 columns; fall back `nvim-dap-virtual-text` from column 80 to `eol` below 100 columns.
   - Set `blink.cmp` documentation `desired_min_width = 30` so docs open below the menu instead of squeezing beside it in narrow panes.
   - Switch Snacks Explorer to a floating layout with `auto_close` below 65 columns; at 65+ columns size the sidebar dynamically via `clamp(floor(columns * 0.4), 24, 40)`.
   - Override `picker.layouts.vertical` (`min_width = 40`, `min_height = 15`) and `picker.layouts.select` (`min_width = 30`, `max_width = 72`, `border = "rounded"`, `auto_hide = { "input" }`) so pickers and confirmations fit narrow 50-80 column panes cleanly.
   - Map `<a-o>` (ignored) and `<a-i>` (hidden) in both Explorer input and list windows and render active toggle pills (`H`/`I`) via a `StatusLine`-aligned right-aligned extmark in `explorer.on_change` / `picker:update_titles` (revisit if Snacks exposes native toggle indicators).
   - Bind `d` to Trash (calling `trash` directly via `vim.system` and refusing if `trash` is unavailable rather than falling back to permanent deletion) and `D` to permanent delete (both normal and visual modes, refusing `picker:cwd()`). Keep `y` for path yanking and bind `Y` to copy actual file objects onto macOS `NSPasteboard` via JXA (`osascript -l JavaScript`).
   - Route picker `<C-q>` and `<a-t>` into Trouble's `snacks` source, filtering out directory items and non-file entries before replacing Trouble's list, and falling back to quickfix if Trouble is unavailable.

5. **Diffs, Rex pane movement, and Enter (`lua/plugins/codediff.lua`, `lua/plugins/neogit.lua`, `lua/plugins/rex.lua`, `lua/plugins/blink.lua`)**
   - Replace `diffview.nvim` (no upstream changes since August 2024) with `codediff.nvim`, which Neogit supports as a diff viewer. It downloads prebuilt libraries from its GitHub releases on first use.
   - Use `rex-navigator.nvim` for `<C-h/j/k/l>` across Neovim windows and Rex panes, loaded only when `REX_BLOCK` is set. Map the keys through lazy.nvim `keys` with `mappings = false` so LazyVim's later window mappings do not replace them. The Rex half is loaded from `~/.config/rex/init.lua` and claims these keys in every pane, including `<C-l>` in shells.
   - Keep AI agents in their own Rex panes or CLIs instead of embedding them in Neovim.
   - Accept completions with `<CR>` only while the menu is visible, and disable ghost text in prose filetypes. Prose hides the menu, so ghost text otherwise made `<CR>` insert an unseen completion instead of a newline.
