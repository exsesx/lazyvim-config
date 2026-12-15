local uv = vim.uv

local root = uv.cwd()
local scan_roots = { "init.lua", "colors", "lua", "scripts", "tests" }
local comment_query = assert(vim.treesitter.query.parse("lua", "(comment) @comment"))

local function collect_lua_files(rel, out)
  local full = root .. "/" .. rel
  local stat = uv.fs_stat(full)
  if not stat then
    return
  end

  if stat.type == "file" then
    if rel:sub(-4) == ".lua" then
      out[#out + 1] = rel
    end

    return
  end

  if stat.type ~= "directory" then
    return
  end

  local entries = {}
  for name in vim.fs.dir(full) do
    entries[#entries + 1] = name
  end
  table.sort(entries)

  for _, name in ipairs(entries) do
    collect_lua_files(rel .. "/" .. name, out)
  end
end

local function is_directive(text)
  return text:match("^%-%-%-@") ~= nil
    or text:match("^%-%-%s*stylua:%s*ignore%s*$") ~= nil
    or text:match("^%-%-%s*stylua:%s*ignore%s+start%s*$") ~= nil
    or text:match("^%-%-%s*stylua:%s*ignore%s+end%s*$") ~= nil
end

local function read_file(path)
  local fd = assert(uv.fs_open(path, "r", 438))
  local stat = assert(uv.fs_fstat(fd))
  local content = assert(uv.fs_read(fd, stat.size, 0))
  assert(uv.fs_close(fd))

  return content
end

local function find_prose_comments(src)
  local parser = vim.treesitter.get_string_parser(src, "lua")
  local tree = parser:parse()[1]
  local comments = {}

  for _, node in comment_query:iter_captures(tree:root(), src) do
    local text = vim.treesitter.get_node_text(node, src):gsub("\r?\n$", "")
    if not is_directive(text) then
      local start_row, _, start_byte = node:start()
      local line_prefix = src:sub(1, start_byte):match("[^\n]*$") or ""
      local _, newlines = text:gsub("\n", "")
      comments[#comments + 1] = {
        line = start_row + 1,
        lines = newlines + 1,
        full_line = line_prefix:match("^%s*$") ~= nil,
        text = text,
      }
    end
  end

  return comments
end

local flags = {}
for _, arg_val in ipairs(_G.arg or {}) do
  flags[arg_val] = true
end

local files = {}
for _, rel in ipairs(scan_roots) do
  collect_lua_files(rel, files)
end
table.sort(files)

local findings = {}
local shed_lines = 0

for _, rel in ipairs(files) do
  for _, comment in ipairs(find_prose_comments(read_file(root .. "/" .. rel))) do
    if comment.full_line then
      shed_lines = shed_lines + comment.lines
    end
    findings[#findings + 1] = { file = rel, comment = comment }
  end
end

if flags["--report"] then
  for _, item in ipairs(findings) do
    io.stdout:write(("%s:%d: %s\n"):format(item.file, item.comment.line, item.comment.text))
  end
  io.stdout:write(
    ("Total: %d prose comments (%d full-line LOC sheddable) across %d files\n"):format(
      #findings,
      shed_lines,
      #files
    )
  )
  os.exit(0)
end

if #findings > 0 then
  io.stderr:write(("Comment lint failed (%d prose comments):\n"):format(#findings))
  for _, item in ipairs(findings) do
    io.stderr:write(("  %s:%d: %s\n"):format(item.file, item.comment.line, item.comment.text))
  end
  os.exit(1)
end

io.stdout:write(("PASS comment lint (0 across %d files)\n"):format(#files))
