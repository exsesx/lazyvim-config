---
name: delete-comment
description: Audit prose code comments, file issues for excuses, move decision records to ADRs, and delete comments so the zero-comment linter passes.
disable-model-invocation: true
---

Audit prose comments in the repository and resolve each by category so `scripts/lint-comments.lua` passes with zero prose comments.

Machine directives (`---@...` LuaLS annotations and `-- stylua: ignore*` formatter directives) are exempt.

## 1. Inventory

Run the comment report across the codebase:

```sh
nvim --headless -u NONE -i NONE -n -l scripts/lint-comments.lua -- --report
```

Done when every reported prose comment (`file:line`) is listed and read in context.

## 2. Categorize and act

Classify every prose comment into exactly one category and apply its action:

| Category | Definition | Action |
| --- | --- | --- |
| **Tautology** | Repeats what is already visible from the code | Delete the comment |
| **Stale** | References outdated behavior, dead code, or irrelevant breadcrumbs | Delete the comment |
| **Excuse** | Justifies a fragile workaround or hacky implementation | Delete the comment and file a GitHub issue (`gh issue create`) describing the hack and its proper fix |
| **Decision Record** | Explains a non-obvious, intentional architectural choice | Move the rationale into an ADR under `docs/adr/` (update `docs/adr/README.md`), then delete the inline comment |

Done when every inventoried comment has been categorized and its action completed.

## 3. Verify

Format and run all verification checks:

```sh
stylua init.lua colors lua scripts tests
stylua --check --color Never init.lua colors lua scripts tests
nvim --headless -u NONE -i NONE -n -l scripts/lint-comments.lua
nvim --headless -u NONE -i NONE -n -l tests/run.lua
git --no-pager diff --check
```

Report the category breakdown, filed issue URLs, updated ADR paths, and exact lines shed.

Done when every check exits 0 with zero prose comments.
