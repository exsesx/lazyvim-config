---@module "snacks"

return {
  "snacks.nvim",
  keys = {
    {
      "<leader><space>",
      function()
        Snacks.picker.smart()
      end,
      desc = "Smart Open",
    },
    {
      "<leader>fd",
      function()
        Snacks.picker.git_diff()
      end,
      desc = "Find Diff",
    },
    {
      "<leader>fB",
      function()
        Snacks.picker("git_branches")
      end,
      desc = "Find Git Branches",
    },
    {
      "<leader>gj",
      function()
        local root = vim.fs.root(0, ".jj")
        if not root then
          vim.notify("Not in a Jujutsu (.jj) workspace", vim.log.levels.WARN)
          return
        end

        if vim.fn.executable("jjui") == 1 then
          Snacks.terminal("jjui", { cwd = root, win = { style = "float" } })
          return
        end

        Snacks.terminal({ "jj", "log" }, {
          cwd = root,
          auto_close = false,
          win = { style = "float" },
        })
      end,
      desc = "Jujutsu (jjui / jj log)",
    },
  },
  ---@type snacks.Config
  opts = {
    image = {
      enabled = true,
      math = {
        enabled = false,
      },
    },
    indent = {
      enabled = true,
      scope = {
        enabled = true,
      },
      chunk = {
        enabled = false,
        char = {
          corner_top = "╭",
          corner_bottom = "╰",
          horizontal = "─",
          vertical = "│",
          arrow = "─",
        },
      },
    },
    scroll = { enabled = false },
    dashboard = {
      preset = {
        -- Cool ASCII project: https://itoa.hex.dance/
        -- ASCII Art: https://patorjk.com/software/taag/#p=testall&c=lua&f=Doh&t=Neovim
        header = [[
███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗
████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║
██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║
██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║
██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║
╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝]],
      },
    },
    scratch = {
      win_by_ft = {
        typescript = {
          keys = {
            ["source"] = {
              "<cr>",
              function(self)
                local function notify(message, level)
                  vim.notify(message, level, {
                    id = "typescript_scratch",
                    title = "Scratch",
                    opts = function(notif)
                      notif.ft = "typescript"
                    end,
                  })
                end

                if vim.fn.executable("bun") ~= 1 then
                  notify("Bun is not available on PATH", vim.log.levels.ERROR)

                  return
                end

                local saved, save_error = pcall(vim.api.nvim_buf_call, self.buf, function()
                  vim.cmd("silent write")
                end)
                if not saved or vim.bo[self.buf].modified then
                  notify(
                    "Could not save scratch: " .. tostring(save_error or "buffer is still modified"),
                    vim.log.levels.ERROR
                  )

                  return
                end

                local started, spawn_error = pcall(
                  vim.system,
                  { "bun", "run", vim.api.nvim_buf_get_name(self.buf) },
                  { text = true },
                  vim.schedule_wrap(function(result)
                    local output = vim.trim(result.stdout or "")
                    local stderr = vim.trim(result.stderr or "")
                    if stderr ~= "" then
                      output = output == "" and stderr or output .. "\n" .. stderr
                    end

                    local level = stderr == "" and vim.log.levels.INFO or vim.log.levels.WARN
                    if result.code ~= 0 then
                      output = "Bun exited with code "
                        .. result.code
                        .. (output == "" and "" or "\n" .. output)
                      level = vim.log.levels.ERROR
                    elseif output == "" then
                      output = "Completed without output"
                    end

                    notify(output, level)
                  end)
                )
                if not started then
                  notify("Could not start Bun: " .. tostring(spawn_error), vim.log.levels.ERROR)
                end
              end,
              desc = "Run buffer (bun)",
              mode = { "n", "x" },
            },
          },
        },
      },
    },
    picker = {
      previewers = {
        diff = {
          style = "syntax",
        },
      },
      layout = {
        fullscreen = false,
        preset = function()
          return vim.o.columns >= 120 and "default" or "vertical"
        end,
      },
      sources = {
        explorer = {
          win = {
            input = {
              keys = {
                ["<Esc>"] = { "", desc = "skip", mode = { "n" } },
              },
            },
            list = {
              keys = {
                ["<Esc>"] = { "", desc = "skip" },
              },
            },
          },
          layout = {
            cycle = false,
            fullscreen = false,
          },
        },
      },
      formatters = {
        file = {
          filename_first = true,
        },
      },
      win = {
        input = {
          keys = {
            -- for ignOre
            ["<a-o>"] = { "toggle_ignored", mode = { "i", "n" } },
            -- for hIdden
            ["<a-i>"] = { "toggle_hidden", mode = { "i", "n" } },
          },
        },
      },
    },
    styles = {
      notification = {
        wo = {
          winblend = 0,
        },
      },
    },
  },
}
