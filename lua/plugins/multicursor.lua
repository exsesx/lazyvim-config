return {
  {
    "jake-stewart/multicursor.nvim",
    branch = "1.0",
    event = "VeryLazy",
    dependencies = {
      {
        "folke/which-key.nvim",
        opts = {
          spec = {
            { "<leader>m", group = "multicursor", mode = { "n", "v" } },
          },
        },
      },
    },
    config = function()
      local mc = require("multicursor-nvim")

      mc.setup()

      local function setup_keymaps()
        local set = vim.keymap.set

        set({ "n", "v" }, "<M-up>", function()
          mc.lineAddCursor(-1)
        end, { desc = "Add cursor above" })

        set({ "n", "v" }, "<M-down>", function()
          mc.lineAddCursor(1)
        end, { desc = "Add cursor below" })

        -- Add or skip adding a new cursor by matching word/selection
        set({ "n", "v" }, "<C-n>", function()
          mc.matchAddCursor(1)
        end, { desc = "Add Matching Cursor" })

        set({ "n", "v" }, "<C-x>", function()
          mc.matchSkipCursor(1)
        end, { desc = "Skip Matching Cursor" })

        set({ "n", "v" }, "<C-p>", function()
          mc.matchAddCursor(-1)
        end)

        -- Add all matches in the document
        set({ "n", "v" }, "g<C-n>", mc.matchAllAddCursors, { desc = "Add All Matching Cursors" })
        set({ "n", "v" }, "<leader>mn", mc.nextCursor, { desc = "Next Cursor" })
        set({ "n", "v" }, "<leader>mp", mc.prevCursor, { desc = "Previous Cursor" })

        -- Delete the main cursor.
        set({ "n", "v" }, "<leader>mx", mc.deleteCursor, { desc = "Delete Main Cursor" })

        -- Add and remove cursors with control + left click.
        set("n", "<M-leftmouse>", mc.handleMouse, { desc = "Handle Cursor Addition With Mouse" })

        -- Easy way to add and remove cursors using the main cursor.
        set({ "n", "v" }, "<c-q>", mc.toggleCursor, { desc = "Toggle Main Cursor" })
        set({ "n", "v" }, "<leader>mt", mc.toggleCursor, { desc = "Toggle Main Cursor" })

        set("n", "<esc>", function()
          if not mc.cursorsEnabled() then
            mc.enableCursors()
          elseif mc.hasCursors() then
            mc.clearCursors()
          else
            vim.cmd("noh")
            LazyVim.cmp.actions.snippet_stop()

            return "<esc>"
          end
        end, { desc = "Escape: Enable, Clear, or Fallback", remap = true, expr = true })

        -- bring back cursors if you accidentally clear them
        set("n", "<leader>gv", mc.restoreCursors, { desc = "Restore Cleared Cursors" })

        -- Align cursor columns.
        set("n", "<leader>ma", mc.alignCursors, { desc = "Align Cursor Columns" })

        -- Append/insert for each line of visual selections.
        set("v", "I", mc.insertVisual, { desc = "Insert at Start of Visual Selection" })
        set("v", "A", mc.appendVisual, { desc = "Append at End of Visual Selection" })

        -- match new cursors within visual selections by regex.
        set("v", "M", mc.matchCursors, { desc = "Match Additional Cursors in Visual Selection" })

        set({ "v", "n" }, "<c-i>", mc.jumpForward, { desc = "Jump Forward" })
        set({ "v", "n" }, "<c-o>", mc.jumpBackward, { desc = "Jump Backward" })
      end

      -- LazyVim installs its defaults during VeryLazy too. Keep these mappings last.
      if package.loaded["config.keymaps"] then
        setup_keymaps()
      else
        vim.api.nvim_create_autocmd("User", {
          pattern = "LazyVimKeymaps",
          once = true,
          callback = setup_keymaps,
        })
      end

      -- Customize how cursors look.
      local hl = vim.api.nvim_set_hl
      hl(0, "MultiCursorCursor", { reverse = true })
      hl(0, "MultiCursorVisual", { link = "Visual" })
      hl(0, "MultiCursorSign", { link = "SignColumn" })
      hl(0, "MultiCursorDisabledCursor", { link = "Visual" })
      hl(0, "MultiCursorDisabledVisual", { link = "Visual" })
      hl(0, "MultiCursorDisabledSign", { link = "SignColumn" })
    end,
  },
}
