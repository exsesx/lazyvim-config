local uv = vim.uv

local root = uv.cwd()
local ratchet_path = root .. "/.comment-ratchet.json"
local scan_roots = { "init.lua", "colors", "lua", "scripts", "tests" }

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
  for name, kind in vim.fs.dir(full) do
    entries[#entries + 1] = { name = name, kind = kind }
  end
  table.sort(entries, function(a, b)
    return a.name < b.name
  end)

  for _, entry in ipairs(entries) do
    collect_lua_files(rel .. "/" .. entry.name, out)
  end
end

local function match_long_bracket(src, pos)
  if src:sub(pos, pos) ~= "[" then
    return nil
  end

  local eq = src:match("^%[(=*)%[", pos)
  if not eq then
    return nil
  end

  return eq, pos + #eq + 2
end

local function is_directive(text)
  return text:match("^%-%-%-@") ~= nil
    or text:match("^%-%-%s*stylua:%s*ignore%s*$") ~= nil
    or text:match("^%-%-%s*stylua:%s*ignore%s+start%s*$") ~= nil
    or text:match("^%-%-%s*stylua:%s*ignore%s+end%s*$") ~= nil
end

local function find_prose_comments(src)
  local comments = {}
  local i = 1
  local n = #src
  local line = 1

  while i <= n do
    local ch = src:sub(i, i)

    if ch == "\n" then
      line = line + 1
      i = i + 1
    elseif ch == '"' or ch == "'" then
      local quote = ch
      i = i + 1
      while i <= n do
        local cur = src:sub(i, i)
        if cur == "\\" then
          if src:sub(i + 1, i + 1) == "\n" then
            line = line + 1
          end
          i = i + 2
        elseif cur == quote then
          i = i + 1
          break
        else
          if cur == "\n" then
            line = line + 1
          end
          i = i + 1
        end
      end
    elseif ch == "[" then
      local eq, after = match_long_bracket(src, i)
      if eq then
        local close_tok = "]" .. eq .. "]"
        local close_start = src:find(close_tok, after, true)
        local end_pos = close_start and (close_start + #close_tok) or (n + 1)
        local chunk = src:sub(i, end_pos - 1)
        local _, newlines = chunk:gsub("\n", "")
        line = line + newlines
        i = end_pos
      else
        i = i + 1
      end
    elseif src:sub(i, i + 1) == "--" then
      local start_line = line
      local line_start = i
      while line_start > 1 and src:sub(line_start - 1, line_start - 1) ~= "\n" do
        line_start = line_start - 1
      end
      local full_line = src:sub(line_start, i - 1):match("^%s*$") ~= nil

      local eq, after = match_long_bracket(src, i + 2)
      local end_pos
      local text
      if eq then
        local close_tok = "]" .. eq .. "]"
        local close_start = src:find(close_tok, after, true)
        end_pos = close_start and (close_start + #close_tok) or (n + 1)
        text = src:sub(i, end_pos - 1)
        local _, newlines = text:gsub("\n", "")
        line = line + newlines
      else
        local nl = src:find("\n", i, true)
        end_pos = nl or (n + 1)
        text = src:sub(i, end_pos - 1)
      end

      if not is_directive(text) then
        local _, newlines = text:gsub("\n", "")
        comments[#comments + 1] = {
          line = start_line,
          lines = newlines + 1,
          full_line = full_line,
          text = text,
        }
      end

      i = end_pos
    else
      i = i + 1
    end
  end

  return comments
end

local function read_file(path)
  local fd = assert(uv.fs_open(path, "r", 438))
  local stat = assert(uv.fs_fstat(fd))
  local content = assert(uv.fs_read(fd, stat.size, 0))
  assert(uv.fs_close(fd))

  return content
end

local function load_ratchet()
  if not uv.fs_stat(ratchet_path) then
    return { max_comments = 0, files = {} }
  end

  local decoded = vim.json.decode(read_file(ratchet_path))
  return {
    max_comments = tonumber(decoded.max_comments) or 0,
    files = type(decoded.files) == "table" and decoded.files or {},
  }
end

local function write_ratchet(total, counts)
  local file_keys = {}
  for path, count in pairs(counts) do
    if count > 0 then
      file_keys[#file_keys + 1] = path
    end
  end
  table.sort(file_keys)

  local lines = {
    "{",
    ('  "max_comments": %d,'):format(total),
  }

  if #file_keys == 0 then
    lines[#lines + 1] = '  "files": {}'
  else
    lines[#lines + 1] = '  "files": {'
    for idx, path in ipairs(file_keys) do
      local suffix = idx < #file_keys and "," or ""
      lines[#lines + 1] = ("    %q: %d%s"):format(path, counts[path], suffix)
    end
    lines[#lines + 1] = "  }"
  end

  lines[#lines + 1] = "}"
  local payload = table.concat(lines, "\n") .. "\n"

  local fd = assert(uv.fs_open(ratchet_path, "w", 420))
  assert(uv.fs_write(fd, payload, 0))
  assert(uv.fs_close(fd))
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

local counts = {}
local findings = {}
local total = 0
local shed_lines = 0

for _, rel in ipairs(files) do
  local comments = find_prose_comments(read_file(root .. "/" .. rel))
  counts[rel] = #comments
  total = total + #comments
  for _, comment in ipairs(comments) do
    if comment.full_line then
      shed_lines = shed_lines + comment.lines
    end
    findings[#findings + 1] = { file = rel, comment = comment }
  end
end

if flags["--update"] then
  write_ratchet(total, counts)
  io.stdout:write(
    ("Updated .comment-ratchet.json: max_comments=%d across %d files\n"):format(total, #files)
  )
  os.exit(0)
end

if flags["--report"] then
  for _, item in ipairs(findings) do
    io.stdout:write(("%s:%d: %s\n"):format(item.file, item.comment.line, item.comment.text))
  end
  io.stdout:write(
    ("Total: %d prose comments (%d full-line LOC sheddable) across %d files\n"):format(
      total,
      shed_lines,
      #files
    )
  )
  os.exit(0)
end

local ratchet = flags["--strict"] and { max_comments = 0, files = {} } or load_ratchet()
local violations = {}
local can_tighten = total < ratchet.max_comments

for _, rel in ipairs(files) do
  local allowed = tonumber(ratchet.files[rel]) or 0
  local actual = counts[rel] or 0
  if actual > allowed then
    violations[#violations + 1] = ("%s: %d comments (ratchet limit %d)"):format(
      rel,
      actual,
      allowed
    )
  elseif actual < allowed then
    can_tighten = true
  end
end

if total > ratchet.max_comments then
  violations[#violations + 1] = ("total: %d comments (ratchet limit %d)"):format(
    total,
    ratchet.max_comments
  )
end

if #violations > 0 then
  io.stderr:write("Comment lint failed:\n")
  for _, msg in ipairs(violations) do
    io.stderr:write("  - " .. msg .. "\n")
  end
  for _, item in ipairs(findings) do
    local allowed = tonumber(ratchet.files[item.file]) or 0
    if (counts[item.file] or 0) > allowed then
      io.stderr:write(("    %s:%d: %s\n"):format(item.file, item.comment.line, item.comment.text))
    end
  end
  os.exit(1)
end

if can_tighten and not flags["--strict"] then
  io.stdout:write(
    ("PASS comment lint (%d/%d); run with --update to tighten .comment-ratchet.json\n"):format(
      total,
      ratchet.max_comments
    )
  )
else
  io.stdout:write(
    ("PASS comment lint (%d/%d across %d files)\n"):format(total, ratchet.max_comments, #files)
  )
end
