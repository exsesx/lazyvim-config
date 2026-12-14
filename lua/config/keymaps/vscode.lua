local vscode = require("vscode")

local map = vim.keymap.set

map("n", "<leader>ghp", function()
  vscode.action("editor.action.dirtydiff.next")
end, { desc = "Preview hunk" })

map("n", "[h", function()
  vscode.action("workbench.action.editor.previousChange")
end, { desc = "Previous hunk" })

map("n", "]h", function()
  vscode.action("workbench.action.editor.nextChange")
end, { desc = "Next hunk" })

map({ "n", "x" }, "<leader>ghr", function()
  vscode.action("git.revertSelectedRanges")
end)

map({ "n" }, "<leader>ghd", function()
  vscode.action("git.openChange")
end)

map("n", "<leader>bd", function()
  vscode.action("workbench.action.closeActiveEditor")
end)

map("n", "]d", function()
  vscode.action("editor.action.marker.next")
end)

map("n", "[d", function()
  vscode.action("editor.action.marker.prev")
end)

map("n", "]]", function()
  vscode.action("editor.action.wordHighlight.next")
end)

map("n", "[[", function()
  vscode.action("editor.action.wordHighlight.prev")
end)

for _, key in ipairs({ "<leader>cr", "<leader>lr" }) do
  map("n", key, function()
    vscode.action("editor.action.rename")
  end, { desc = "Rename Symbol" })
end

for _, key in ipairs({ "<leader>cf", "<leader>lf" }) do
  map("n", key, function()
    vscode.action("editor.action.formatDocument")
  end, { desc = "Format Document" })

  -- vscode.action supplies the active visual range and restores the selection.
  map("x", key, function()
    vscode.action("editor.action.formatSelection")
  end, { desc = "Format Selection" })
end

for _, key in ipairs({ "<leader>cd", "<leader>ld" }) do
  map("n", key, function()
    vscode.action("editor.action.showHover")
  end, { desc = "Show Hover and Diagnostics" })
end

for _, key in ipairs({ "<leader>cR", "<leader>lR" }) do
  map("n", key, function()
    -- Rename uses the Explorer selection, so first reveal the active workspace file.
    vscode.eval_async([[
      const uri = vscode.window.activeTextEditor?.document.uri;
      if (!uri || !vscode.workspace.getWorkspaceFolder(uri)) {
        vscode.window.showWarningMessage("Open a file inside a workspace to rename it.");
        return;
      }

      await vscode.commands.executeCommand("revealInExplorer", uri);
      await vscode.commands.executeCommand("renameFile");
    ]])
  end, { desc = "Rename File in Explorer" })
end

map("n", "<leader>e", function()
  vscode.action("workbench.view.explorer")
end)

map("n", "<leader>ss", function()
  vscode.action("workbench.action.gotoSymbol")
end)

map("n", "<leader>sS", function()
  vscode.action("workbench.action.showAllSymbols")
end)

-- Single-command shortcuts, matching ~/.config/zed/keymap.json where Zed has an equivalent.
local actions = {
  -- Files and search
  { "<leader>ff", "workbench.action.quickOpen", "Find Files" },
  { "<leader>fr", "workbench.action.quickOpen", "Recent Files" },
  { "<leader>fb", "workbench.action.showAllEditorsByMostRecentlyUsed", "Buffers" },
  { "<leader>,", "workbench.action.showAllEditorsByMostRecentlyUsed", "Buffers" },
  { "<leader>fn", "workbench.action.files.newUntitledFile", "New File" },
  { "<leader>fp", "workbench.action.openRecent", "Projects" },
  { "<leader>fc", "workbench.action.openSettingsJson", "Settings" },
  { "<leader>fB", "git.checkout", "Git Branches" },
  { "<leader>sg", "workbench.action.findInFiles", "Grep" },
  { "<leader>sr", "workbench.action.replaceInFiles", "Search and Replace" },
  { "<leader>sb", "actions.find", "Buffer Lines" },
  { "<leader>sk", "workbench.action.openGlobalKeybindings", "Keymaps" },
  { "<leader>sd", "workbench.actions.view.problems", "Diagnostics" },
  { "<leader>xx", "workbench.actions.view.problems", "Diagnostics" },
  { "<leader>:", "workbench.action.showCommands", "Command Palette" },

  -- Code
  { "<leader>ca", "editor.action.quickFix", "Code Action", { "n", "x" } },
  { "<leader>co", "editor.action.organizeImports", "Organize Imports" },
  { "<leader>cs", "outline.focus", "Symbols Outline" },
  { "<leader>cS", "references-view.findReferences", "References" },

  -- Buffers and windows
  { "<leader>bo", "workbench.action.closeOtherEditors", "Delete Other Buffers" },
  { "<leader>bl", "workbench.action.closeEditorsToTheLeft", "Delete Buffers to the Left" },
  { "<leader>br", "workbench.action.closeEditorsToTheRight", "Delete Buffers to the Right" },
  { "<leader>bp", "workbench.action.pinEditor", "Pin Buffer" },
  { "<leader>bP", "workbench.action.unpinEditor", "Unpin Buffer" },
  { "<leader>bb", "workbench.action.openPreviousRecentlyUsedEditorInGroup", "Other Buffer" },
  { "<leader>`", "workbench.action.openPreviousRecentlyUsedEditorInGroup", "Other Buffer" },
  { "<leader>-", "workbench.action.splitEditorDown", "Split Below" },
  { "<leader>|", "workbench.action.splitEditorRight", "Split Right" },
  { "<leader>ws", "workbench.action.splitEditorDown", "Split Below" },
  { "<leader>wv", "workbench.action.splitEditorRight", "Split Right" },
  { "<leader>wd", "workbench.action.closeEditorsAndGroup", "Delete Window" },
  { "<leader>wm", "workbench.action.toggleMaximizeEditorGroup", "Zoom Window" },
  { "-", "workbench.files.action.showActiveFileInExplorer", "Reveal in Explorer" },

  -- Git
  { "<leader>gg", "workbench.view.scm", "Git" },
  { "<leader>gs", "workbench.view.scm", "Git Status" },
  { "<leader>gb", "git.blame.toggleEditorDecoration", "Git Blame" },
  { "<leader>ub", "git.blame.toggleEditorDecoration", "Toggle Git Blame" },
  { "<leader>gB", "issue.openGithubPermalink", "Git Browse (open)" },
  { "<leader>gY", "issue.copyGithubPermalink", "Git Browse (copy)" },
  { "<leader>ghs", "git.stageSelectedRanges", "Stage Hunk", { "n", "x" } },
  { "<leader>ghu", "git.unstageSelectedRanges", "Unstage Hunk", { "n", "x" } },
  { "<leader>ghS", "git.stage", "Stage Buffer" },
  { "<leader>ghR", "git.clean", "Reset Buffer" },
  { "<leader>ghc", "workbench.files.action.compareWithClipboard", "Compare with Clipboard" },

  -- UI
  { "<leader>uw", "editor.action.toggleWordWrap", "Toggle Wrap" },
  { "<leader>mp", "markdown.showPreview", "Markdown Preview" },
  { "<leader>mP", "markdown.showPreviewToSide", "Markdown Preview to the Side" },
  { "<leader>qq", "workbench.action.quit", "Quit" },

  -- AI (Cursor)
  { "<leader>aa", "workbench.action.toggleAuxiliaryBar", "Toggle Agent" },
  { "<leader>ae", "aipopup.action.modal.generate", "Inline Edit", { "n", "x" } },

  -- Tests (neotest)
  { "<leader>tt", "testing.runCurrentFile", "Run File" },
  { "<leader>tr", "testing.runAtCursor", "Run Nearest" },
  { "<leader>tT", "testing.runAll", "Run All Test Files" },
  { "<leader>tl", "testing.reRunLastRun", "Run Last" },
  { "<leader>td", "testing.debugAtCursor", "Debug Nearest" },
  { "<leader>to", "testing.showMostRecentOutput", "Show Output" },

  -- Debugger (nvim-dap, with do/dO swapped as in lua/plugins/dap.lua)
  { "<leader>db", "editor.debug.action.toggleBreakpoint", "Toggle Breakpoint" },
  { "<leader>dB", "editor.debug.action.conditionalBreakpoint", "Breakpoint Condition" },
  { "<leader>dc", "workbench.action.debug.continue", "Continue" },
  { "<leader>ds", "workbench.action.debug.start", "Start" },
  { "<leader>dC", "editor.debug.action.runToCursor", "Run to Cursor" },
  { "<leader>di", "workbench.action.debug.stepInto", "Step Into" },
  { "<leader>do", "workbench.action.debug.stepOver", "Step Over" },
  { "<leader>dO", "workbench.action.debug.stepOut", "Step Out" },
  { "<leader>dP", "workbench.action.debug.pause", "Pause" },
  { "<leader>dt", "workbench.action.debug.stop", "Terminate" },
  { "<leader>dl", "workbench.action.debug.restart", "Restart" },
  { "<leader>dr", "workbench.debug.action.toggleRepl", "Toggle REPL" },
  { "<leader>du", "workbench.view.debug", "Debug View" },
}

for _, item in ipairs(actions) do
  local lhs, command, desc, modes = unpack(item)

  map(modes or "n", lhs, function()
    vscode.action(command)
  end, { desc = desc })
end

-- Don't wait for Neovim's built-in grr/grn/gra defaults.
map("n", "gr", function()
  vscode.action("editor.action.goToReferences")
end, { desc = "References", nowait = true })

-- Zed's Space 1-9 open the editor at that tab position.
for index = 1, 9 do
  map("n", "<leader>" .. index, function()
    vscode.action("workbench.action.openEditorAtIndex" .. index)
  end, { desc = "Go to Buffer " .. index })
end

map("n", "<leader>sw", function()
  vscode.action("workbench.action.findInFiles", {
    args = { { query = vim.fn.expand("<cword>"), isRegex = false, matchWholeWord = true } },
  })
end, { desc = "Grep Word" })

-- Clipboard references, matching copy-utils.lua in the terminal.
local function copy_reference(absolute)
  local line = vim.fn.line(".")
  local visual = vim.fn.mode():match("^[vV\22]") ~= nil
  local location = tostring(line)

  if visual then
    local anchor = vim.fn.line("v")
    location = math.min(anchor, line) .. "-" .. math.max(anchor, line)
  end

  vscode.eval_async(
    [[
      const uri = vscode.window.activeTextEditor?.document.uri;
      if (!uri || uri.scheme === "untitled") {
        vscode.window.showWarningMessage("Buffer has no file path to copy.");
        return;
      }

      // Relative paths can identify different files in a multi-root workspace.
      const multiRoot = (vscode.workspace.workspaceFolders?.length ?? 0) > 1;
      const file = args.absolute || multiRoot ? uri.fsPath : vscode.workspace.asRelativePath(uri, false);
      const text = `${file}:${args.location}`;
      await vscode.env.clipboard.writeText(text);
      vscode.window.showInformationMessage(`Copied: ${text}`);
    ]],
    { args = { absolute = absolute, location = location } }
  )

  if visual then
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "n", false)
  end
end

for _, reference in ipairs({
  { key = "<leader>xa", absolute = true, label = "absolute file path" },
  { key = "<leader>xy", absolute = false, label = "file path" },
}) do
  map({ "n", "x" }, reference.key, function()
    copy_reference(reference.absolute)
  end, { desc = "Copy " .. reference.label .. " and line number to clipboard" })
end

map("n", "<leader>xo", function()
  vscode.eval_async([[
    const input = (await vscode.env.clipboard.readText()).trim();
    if (!input) {
      vscode.window.showErrorMessage("Clipboard is empty");
      return;
    }

    const resolve = async (path) => {
      const candidates = path.startsWith("/")
        ? [vscode.Uri.file(path)]
        : (vscode.workspace.workspaceFolders ?? []).map((folder) => vscode.Uri.joinPath(folder.uri, path));

      for (const uri of candidates) {
        try {
          return { uri, stat: await vscode.workspace.fs.stat(uri) };
        } catch {}
      }
    };

    let target = await resolve(input);
    let line;
    if (!target) {
      const match = input.match(/^(.+):L?(\d+)(?:-\d+)?$/);
      if (match) {
        target = await resolve(match[1]);
        line = Number(match[2]);
      }
    }

    if (!target) {
      vscode.window.showErrorMessage(`Invalid file or directory: ${input}`);
      return;
    }

    if (target.stat.type & vscode.FileType.Directory) {
      await vscode.commands.executeCommand("revealInExplorer", target.uri);
      return;
    }

    const editor = await vscode.window.showTextDocument(target.uri);
    if (line) {
      const index = Math.min(Math.max(line, 1), editor.document.lineCount) - 1;
      const position = new vscode.Position(index, 0);
      editor.selection = new vscode.Selection(position, position);
      editor.revealRange(new vscode.Range(position, position), vscode.TextEditorRevealType.InCenter);
    }
  ]])
end, { desc = "Go to location in clipboard" })
