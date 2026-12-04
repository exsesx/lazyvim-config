-- Run with: nvim --headless -u NONE -i NONE -n -l tests/run.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.g.mapleader = " "
vim.o.hidden = true
vim.o.swapfile = false
vim.o.shadafile = "NONE"

local temp = vim.fn.tempname()
vim.fn.mkdir(temp, "p")
temp = assert(vim.uv.fs_realpath(temp))
vim.env.NVIM_LOG_FILE = temp .. "/nvim.log"
local passed = 0
local failed = 0
local notifications = {}
local cleanup = {}
local clipboard = { "", "v" }

vim.g.clipboard = {
  name = "test clipboard",
  copy = {
    ["+"] = function(lines, regtype)
      clipboard = { lines, regtype }
    end,
  },
  paste = {
    ["+"] = function()
      return clipboard
    end,
  },
  cache_enabled = 0,
}

vim.notify = function(message, level, opts)
  notifications[#notifications + 1] = { message = message, level = level, opts = opts }
end

local function equal(actual, expected)
  assert(vim.deep_equal(actual, expected), vim.inspect(actual) .. " != " .. vim.inspect(expected))
end

local function keys(input)
  vim.api.nvim_feedkeys(vim.keycode(input), "xt", false)
end

local function buffer(lines)
  vim.cmd.enew()
  vim.api.nvim_buf_set_lines(0, 0, -1, false, lines or { "one", "two", "three", "four", "five" })

  return vim.api.nvim_get_current_buf()
end

local function stub(target, key, value)
  local original = target[key]
  cleanup[#cleanup + 1] = function()
    target[key] = original
  end
  target[key] = value
end

local function test(name, fn)
  keys("<Esc>")
  vim.cmd("silent! tabonly!")
  vim.cmd("silent! only!")
  notifications = {}
  cleanup = {}

  local cwd = vim.fn.getcwd()
  local ok, err = xpcall(fn, debug.traceback)
  vim.cmd.cd(vim.fn.fnameescape(cwd))
  for i = #cleanup, 1, -1 do
    cleanup[i]()
  end

  if ok then
    passed = passed + 1
    io.stdout:write("PASS " .. name .. "\n")
  else
    failed = failed + 1
    io.stderr:write("FAIL " .. name .. "\n" .. err .. "\n")
  end
end

test("Git mappings preserve normal and forward/reverse visual ranges", function()
  local calls = {}
  local toggles = 0
  package.loaded.gitsigns = {
    stage_hunk = function()
      toggles = toggles + 1
    end,
  }
  vim.api.nvim_create_user_command("Gitsigns", function(opts)
    calls[#calls + 1] = { opts.args, opts.range, opts.line1, opts.line2 }
  end, { nargs = 1, range = true })

  local buf = buffer()
  local opts = {
    on_attach = function(attached)
      -- These are LazyVim's range-aware mappings, retained by the local spec.
      for _, action in ipairs({ { "s", "stage_hunk" }, { "r", "reset_hunk" } }) do
        vim.keymap.set(
          { "n", "x" },
          "<leader>gh" .. action[1],
          ":Gitsigns " .. action[2] .. "<CR>",
          {
            buffer = attached,
          }
        )
      end
    end,
  }
  dofile("lua/plugins/gitsigns.lua").opts(nil, opts)
  opts.on_attach(buf)

  keys("2G ghs")
  keys("2GVj ghs")
  keys("4GVkk ghr")
  keys("3G ghr")
  keys(" ghu")
  equal(calls, {
    { "stage_hunk", 0, 2, 2 },
    { "stage_hunk", 2, 2, 3 },
    { "reset_hunk", 2, 2, 4 },
    { "reset_hunk", 0, 3, 3 },
  })
  equal(toggles, 1)
end)

local ctx = {
  test = test,
  equal = equal,
  keys = keys,
  buffer = buffer,
  stub = stub,
  temp = temp,
  notifications = function()
    return notifications
  end,
}

for _, suite in ipairs({ "references", "clipboard", "processes", "keymaps" }) do
  dofile("tests/" .. suite .. ".lua")(ctx)
end

vim.fn.delete(temp, "rf")
io.stdout:write(string.format("%d checks passed; %d failed\n", passed, failed))
vim.cmd(failed == 0 and "qa!" or "cquit 1")
