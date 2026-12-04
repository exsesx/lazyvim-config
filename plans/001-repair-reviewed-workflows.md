# Plan 001: Repair reviewed workflows and clarify ownership

## Status

- State: DONE, applied locally on 2026-09-27; unstaged and uncommitted
- Priority: P1
- Effort: M
- Risk: MED, primarily keymap loading and asynchronous execution
- Depends on: none
- Category: bug, performance, tests, architecture, documentation
- Planned at: `c8b420a`, 2026-09-27, with existing local lockfile changes and a new Swift spec

## Execution contract

The user requested all findings from the configuration review be fixed. Work in the supplied isolated worktree. Do not commit, stage, push, change branches, install dependencies, or modify the original configuration until the reviewer explicitly sends the application step. This overrides the generic executor template's commit instruction. The reviewer maintains this index.

Drift check, before any edit:

```sh
git --no-pager diff --stat c8b420a..HEAD -- lua/config lua/plugins
git --no-pager diff -- lua/config lua/plugins
```

Expected: no tracked source changes. The pre-existing untracked Swift spec and modified lockfile are copied into the worktree as baseline and must remain byte-for-byte unchanged.

## Why this matters

Visual Git actions currently discard the selection range. Copied visual references cannot be reopened, clipboard comparisons mishandle a one-line selection and repeated use, and the TypeScript scratch action reads old disk contents. Some plugin mappings live apart from their configuration, and the VS Code visual formatting route still points at the terminal formatter. Fix these behaviors through existing interfaces, then add small reusable checks without introducing a configuration framework.

## Current state and evidence

- `lua/plugins/gitsigns.lua:13-14` overrides upstream visual mappings with bare `gs.stage_hunk` and `gs.reset_hunk`. Installed LazyVim uses `:Gitsigns stage_hunk<CR>` / `:Gitsigns reset_hunk<CR>` in normal and visual modes. Gitsigns' installed `CacheEntry:get_hunk` selects the cursor hunk when no range is supplied. Keep the custom normal-mode staging toggle.
- `lua/config/keymaps/copy-utils.lua:24,44` emits `path:12-18`. Its opener at lines 57-62 recognizes `:L12-18` or `:12` and passes unchecked line numbers to cursor placement. Absolute and relative writers duplicate selection logic.
- `lua/config/autocmds/diffclipboard.lua:23-25` infers an omitted range from equality with the cursor line instead of `opts.range`. Lines 43-45 reuse two global buffer names, causing E95 with simultaneous comparisons.
- `lua/plugins/snacks.lua:64-78` calls `vim.fn.system({ "bun", "run", vim.api.nvim_buf_get_name(self.buf) })`. Installed Snacks scratch saves only on `BufHidden`; running while editing can read old contents or a nonexistent file.
- `lua/plugins/neo-tree.lua:53` calls `vim.fn.system({ "qlmanage", "-p", node.path })`, blocking editing while the preview process runs.
- `lua/config/keymaps/undotree.lua:7` invokes `:Undotree` without loading the bundled optional `nvim.undotree` package. Neovim 0.12 provides the package; `:packadd nvim.undotree` exposes the command.
- `lua/config/keymaps.lua:5-10` glob-loads all modules. Most have terminal guards. `muscle-memory.lua:13` routes both normal and visual formatting to `<leader>cf`; `vscode.lua:58-60` only replaces the normal route.
- Multicursor setup and mappings live in `lua/plugins/multicursor.lua` and `lua/config/keymaps/multicursor.lua`. Oil is similarly split; the Neogit mapping is in `keymaps/git.lua`. Diffview and Precognition already own their mappings in their plugin specs.
- No tests, setup README, domain glossary, or ADRs exist. Neovim 0.12.5 and StyLua are installed. Source syntax and formatting pass. The Swift integration was already checked for LSP, completion, hover, formatting, parser, and breakpoint behavior.

## Conventions and constraints

Lua, two spaces, 100-column StyLua. Separate logical blocks; put a blank line before return after preceding statements. Prefer declarative specs and local helpers. `lua/plugins/diffview.lua` and `precognition.lua` exemplify plugin-owned keymaps. Preserve all shortcut keys and user preferences, including autoformat=false, quiet prose completion, theme, and plugin choices.

The existing keymap/command interface is the test surface. Keep reference grammar internal to its current module. Do not create a generic clipboard, process, host, or plugin registry. There is no need to relocate DiffClipboard merely to change its directory name.

## Scope

Only these existing files may change:

- `lua/plugins/gitsigns.lua`
- `lua/config/keymaps/copy-utils.lua`
- `lua/config/autocmds/diffclipboard.lua`
- `lua/plugins/snacks.lua`
- `lua/plugins/neo-tree.lua`
- `lua/config/keymaps.lua`
- `lua/config/keymaps/muscle-memory.lua`
- `lua/config/keymaps/vscode.lua`
- `lua/config/keymaps/undotree.lua`
- `lua/config/keymaps/git.lua`
- `lua/config/keymaps/other.lua`
- `lua/config/keymaps/treesitter.lua`
- `lua/config/keymaps/multicursor.lua` (delete after migration)
- `lua/config/keymaps/oil.lua` (delete after migration)
- `lua/plugins/multicursor.lua`
- `lua/plugins/oil.lua`
- `lua/plugins/neogit.lua`

May create: `tests/run.lua`, a few focused `tests/*.lua` files if this improves readability, and `README.md`.

Out of scope: `lazy-lock.json`, `lazyvim.json`, `lua/plugins/swift.lua`, global editor options, theme/completion settings, other repositories, user data, unrelated plugins, agent instructions, or dependencies. Do not put private absolute machine paths or one-off verification logs in repository documentation.

## Commands and expected results

Run from the worktree root, using the installed binaries as resolved by the executor:

| Purpose | Command | Expected result |
| --- | --- | --- |
| Behavioral checks | `nvim --headless -u NONE -i NONE -n -l tests/run.lua` | Exit 0 and named checks passing |
| Formatting | `stylua --check --color Never init.lua lua tests` | Exit 0 |
| Diff whitespace | `git --no-pager diff --check` | Exit 0 |
| Scope | `git --no-pager status --porcelain=v1` | Only allowed paths, plus unchanged baseline Swift/lockfile |

The test command is the new interface to implement, not a pre-existing script. No dependency install is needed. Use ordinary headless Neovim, real temporary buffers/files, and narrowly scoped stand-ins for external editor/plugin/process calls. Never run the complete user configuration in the main tree as part of the tests; it can auto-install tools.

## Steps

### 1. Add focused behavior checks and fix Git selections

Build a small test runner with plain Lua assertions and a nonzero exit on failures. No new test framework or lockfile. Check actual mappings/commands and observable buffer outcomes. Preserve upstream range-aware stage/reset behavior rather than replacing it with callbacks that drop selection metadata. Keep the normal staging toggle.

Verification: the test command passes for normal and visual dispatch, including partial/reversed selections; selected range metadata reaches the command handler. A stand-in Gitsigns command is acceptable for mapping tests, but assertions must cover the range supplied by real key presses, not only callback identity.

### 2. Give file references one set of internal rules

Consolidate repeated copy logic within copy-utils.lua. Preserve absolute/relative normal and visual mappings. Open plain existing paths and references ending in `:12`, `:12-18`, `:L12`, or `:L12-18`, navigating to the first indicated line. Prefer a literal existing path before treating its colon suffix as metadata. Retain proper escaping for spaces and Ex-special characters. Clamp stale/zero line numbers to valid buffer bounds, and handle invalid references through readable notifications rather than uncaught errors.

Verification: copy then open through the actual mappings for absolute/relative paths, normal lines, forward/reversed visual selections, and file names with spaces. Check plain paths, supported L-prefixed input, empty/invalid clipboard input, and out-of-bounds locations. No new exported parser interface just for tests.

### 3. Fix clipboard comparison command behavior

Use command range metadata to distinguish no range from an explicit one-line range. Preserve whole-buffer behavior when omitted. Give each scratch buffer a unique descriptive name so multiple comparisons coexist. Preserve nofile/wipe behavior, original filetype, CRLF handling, diff windows, and source buffer contents.

Verification: no range, one line, multiple lines, visual selection, and two simultaneously open comparisons produce the requested text with no E95 or partial tab.

### 4. Run external tools without blocking and use current scratch contents

Save the TypeScript scratch buffer explicitly before execution, then launch Bun asynchronously with `vim.system` and a scheduled result notification. Handle write failure, missing executable/process launch failure, nonzero exit, stderr, and empty successful output. Preserve the scratch notification ID and key. Do not start execution after a failed save, and do not block waiting for completion.

Launch Quick Look asynchronously from the existing mapping, with sensible error reporting, without opening a terminal or replacing the process with a shared runner abstraction.

Verification: test new/edited scratch contents reaching the process, success/failure reporting, and no launch on failed save. Use a narrow process stand-in to avoid running user code or opening Quick Look; also exercise async completion scheduling. Static review must confirm neither callback calls a blocking wait.

### 5. Clarify host and plugin keymap ownership

Replace implicit glob ordering with a short, explicit shared/terminal/VS Code loading decision. Keep the host-specific aliases owned by the appropriate branch. Fix normal/visual format routes in VS Code using native document/selection actions. Verify the VSCode Neovim action range behavior in its official documentation; preserve the visual selection when dispatching. Inspect rename and diagnostic aliases so no newly moved alias depends on an unavailable terminal plugin; do not invent unrelated host features.

Move Oil and Neogit shortcut definitions into their existing plugin specs. Move multicursor mappings into its setup owner after `mc.setup()`, preserving VeryLazy loading and all Escape behavior. Correct swapped Next/Previous descriptions while preserving the actual keys. Remove now-unused multicursor/oil keymap files. Keep ordinary editing shortcuts in the configuration keymap modules.

Load `nvim.undotree` lazily inside the undo shortcut before invoking it; preserve the user's shortcut and bundled UI choice.

Verification: terminal/VS Code registration checks, normal and visual formatting action checks, plugin-owned shortcut checks, multicursor Escape cases, and actual bundled undo command loading. No dangling module imports or duplicate Oil/Neogit/multicursor registrations remain. Tests must not require a live VS Code connection.

### 6. Document requirements and the verification workflow

Write a concise README documenting Neovim 0.12+, Git, LazyVim/lazy.nvim bootstrap, optional Xcode Swift tools, Bun scratch execution, macOS Quick Look, and external Markdown/SQL lint configuration assumptions. Use portable home-relative paths only where needed. Explain where shared/host/plugin/language settings now live, how to run checks, and a short checklist for adding a language. Preserve the existing manual-formatting preference.

Verification: every documented command matches the implemented runner and checked tool behavior. No private absolute paths, credentials, session notes, or machine-specific logs are included.

### 7. Final verification and handoff

Run every command above. Compile all Lua files with Neovim loadfile checks without executing the complete configuration. Review the formatted diff for behavior preservation and scope. Report limitations honestly: adapter tests do not prove a live VS Code UI, Quick Look session, or every installed language.

Do not apply the patch to the original config until reviewer approval arrives. Then the reviewer will supply a scoped, baseline-checked application instruction. No Git commit or merge is authorized.

## Done criteria

- All reported correctness/performance findings are repaired with focused regression checks.
- File-reference logic has one internal grammar; host and plugin keymaps have explicit owners.
- Behavioral checks, syntax compilation, formatting, and diff checks pass.
- No runtime dependency or lockfile change is introduced.
- Original user preferences and baseline Swift/lockfile content are preserved.
- README documents actual requirements and commands.
- No files outside scope change; reviewer updates the plan index.

## Stop conditions

Report rather than silently broadening the work if source has drifted, a dependency must be installed, a change needs an out-of-scope file, external user data would be modified, or two reasonable attempts cannot resolve a verification failure. A smaller documented adjustment within the intended behavior is acceptable for review.

## Maintenance notes

LazyVim upgrades can change default keymaps. Re-run behavior checks after updates, especially range actions and host routing. Keep tests at user-visible interfaces rather than asserting helper layout. Keep machine-specific setup documented without trying to turn the configuration into a cross-platform distribution.

## Completion

All seven steps passed review. The patch also repairs an existing clipboard comparison defect where only one window entered diff mode. Multicursor mappings register after LazyVim defaults when necessary. VS Code file rename reveals the active workspace file before invoking the native Explorer rename action.

Verification passed: 14 behavioral checks, 49 Lua files compiled, StyLua, diff whitespace, and isolated startup with installed plugins. The behavioral, formatting, and diff checks passed again after application to the working configuration. All applied files match the reviewed content; untouched baseline files remain unchanged. VS Code and external process calls use stand-ins in the tests, so live VS Code and Quick Look UI behavior remains unverified.
