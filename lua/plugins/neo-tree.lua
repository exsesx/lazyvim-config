return {
  "nvim-neo-tree/neo-tree.nvim",
  optional = true,
  opts = {
    window = {
      width = function()
        return math.max(24, math.min(40, math.floor(vim.o.columns * 0.4)))
      end,
    },
    default_component_configs = {
      icon = {
        provider = function(icon, node)
          local text, hl
          local mini_icons = require("mini.icons")
          if node.type == "file" then
            text, hl = mini_icons.get("file", node.name)
          elseif node.type == "directory" then
            text, hl = mini_icons.get("directory", node.name)
            if node:is_expanded() then
              text = nil
            end
          end

          if text then
            icon.text = text
          end
          if hl then
            icon.highlight = hl
          end
        end,
      },
      kind_icon = {
        provider = function(icon, node)
          icon.text, icon.highlight = require("mini.icons").get("lsp", node.extra.kind.name)
        end,
      },
      git_status = {
        symbols = {
          added = "", -- or "✚", but this is redundant info if you use git_status_colors on the name
          modified = "", -- or "", but this is redundant info if you use git_status_colors on the name
          deleted = "✖", -- this can only be used in the git_status source
          renamed = "󰁕", -- this can only be used in the git_status source
          untracked = "",
          ignored = " ",
          unstaged = "󰄱",
          staged = "󰱒",
          conflict = "",
        },
      },
    },
    filesystem = {
      window = {
        mappings = {
          ["d"] = "delete",
          ["D"] = "trash",
          ["L"] = {
            function(state)
              local node = state.tree:get_node()
              if not node or not node.path then
                vim.notify("Select a file or directory for Quick Look", vim.log.levels.ERROR)

                return
              end

              if vim.fn.executable("qlmanage") ~= 1 then
                vim.notify("Quick Look requires macOS qlmanage", vim.log.levels.ERROR)

                return
              end

              local started, spawn_error = pcall(
                vim.system,
                { "qlmanage", "-p", node.path },
                { text = true },
                vim.schedule_wrap(function(result)
                  if result.code ~= 0 then
                    local details = vim.trim(result.stderr or "")
                    vim.notify(
                      "Quick Look exited with code "
                        .. result.code
                        .. (details == "" and "" or ": " .. details),
                      vim.log.levels.ERROR
                    )
                  end
                end)
              )
              if not started then
                vim.notify(
                  "Could not start Quick Look: " .. tostring(spawn_error),
                  vim.log.levels.ERROR
                )
              end
            end,
            desc = "Quick Look",
          },
          ["Z"] = "expand_all_nodes",
        },
      },
      commands = {
        open_visual = function(state, selected_nodes)
          if #selected_nodes == 0 then
            return
          end

          -- Check what types of nodes we have
          local has_files = false
          local has_directories = false
          local has_expanded_directory = false

          for _, node in ipairs(selected_nodes) do
            if node.type == "file" then
              has_files = true
            elseif node.type == "directory" then
              has_directories = true
              if node:is_expanded() then
                has_expanded_directory = true
              end
            end
          end

          -- If we have any directories (regardless of files)
          if has_directories then
            -- If any directory is expanded, collapse all directories
            if has_expanded_directory then
              for _, node in ipairs(selected_nodes) do
                if node.type == "directory" and node:is_expanded() then
                  node:collapse()
                end
              end
            else
              -- If all directories are collapsed, expand all
              for _, node in ipairs(selected_nodes) do
                if node.type == "directory" and not node:is_expanded() then
                  node:expand()
                end
              end
            end
            -- Refresh the tree to show the changes
            require("neo-tree.sources.manager").refresh(state.name)

          -- If only files, open them for editing
          elseif has_files then
            for _, node in ipairs(selected_nodes) do
              if node.type == "file" then
                vim.cmd("edit " .. vim.fn.fnameescape(node.path))
              end
            end
          end
        end,
      },
    },
  },
}
