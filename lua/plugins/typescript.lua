local plugin_detectors = {
  ["typescript-svelte-plugin"] = {
    ft = "svelte",
    files = {
      "svelte.config.js",
      "svelte.config.mjs",
      "svelte.config.cjs",
      "svelte.config.ts",
    },
    deps = { "svelte", "@sveltejs/kit" },
  },
  ["@vue/typescript-plugin"] = {
    ft = "vue",
    files = {
      "vue.config.js",
      "vue.config.cjs",
      "vue.config.mjs",
      "vue.config.ts",
      "nuxt.config.js",
      "nuxt.config.ts",
      "nuxt.config.mjs",
      "nuxt.config.cjs",
    },
    deps = { "vue", "nuxt" },
  },
  ["@astrojs/ts-plugin"] = {
    ft = "astro",
    files = {
      "astro.config.js",
      "astro.config.mjs",
      "astro.config.cjs",
      "astro.config.ts",
      "astro.config.mts",
    },
    deps = { "astro" },
  },
}

local native_filetypes = {
  javascript = true,
  javascriptreact = true,
  typescript = true,
  typescriptreact = true,
}

local project_markers = {
  { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock" },
  { ".git" },
}

local function read_package_json(root)
  local file = io.open(root .. "/package.json", "r")
  if not file then
    return nil
  end

  local content = file:read("*a")
  file:close()

  local ok, decoded = pcall(vim.json.decode, content)
  if not ok or type(decoded) ~= "table" then
    return nil
  end

  return decoded
end

local function has_dependency(pkg, names)
  if not pkg then
    return false
  end

  for _, field in ipairs({ "dependencies", "devDependencies", "peerDependencies" }) do
    local section = pkg[field]
    if type(section) == "table" then
      for _, name in ipairs(names) do
        if section[name] ~= nil then
          return true
        end
      end
    end
  end

  return false
end

local function has_any_file(root, files)
  for _, name in ipairs(files) do
    if vim.uv.fs_stat(root .. "/" .. name) ~= nil then
      return true
    end
  end

  return false
end

local function uses_framework(detector, root, pkg)
  return has_any_file(root, detector.files) or has_dependency(pkg, detector.deps)
end

local function uses_native_server(bufnr)
  if not native_filetypes[vim.bo[bufnr].filetype] then
    return false
  end

  local root = vim.fs.root(bufnr, project_markers)
  if not root then
    return false
  end

  local typescript = read_package_json(root .. "/node_modules/typescript")
  local version = typescript and vim.version.parse(typescript.version or "")
  if not version or version.major < 7 then
    return false
  end

  local pkg = read_package_json(root)
  for _, detector in pairs(plugin_detectors) do
    if uses_framework(detector, root, pkg) then
      return false
    end
  end

  return true
end

local function attach_when(root_dir, predicate)
  return function(bufnr, on_dir)
    if predicate(bufnr) then
      root_dir(bufnr, on_dir)
    end
  end
end

local function plugin_enabled_for_root(plugin_name, root, pkg)
  local detector = plugin_detectors[plugin_name]
  if not detector then
    return true
  end

  if vim.bo.filetype == detector.ft then
    return true
  end

  if not root or root == "" then
    return false
  end

  return uses_framework(detector, root, pkg)
end

return {
  {
    "neovim/nvim-lspconfig",
    optional = true,
    opts = function(_, opts)
      opts.servers = opts.servers or {}
      opts.servers.vtsls = opts.servers.vtsls or {}

      local vtsls = opts.servers.vtsls
      vtsls.settings = vim.tbl_deep_extend("force", vtsls.settings or {}, {
        typescript = {
          tsserver = {
            maxTsServerMemory = 8192,
          },
        },
      })

      local prev_before_init = vtsls.before_init
      vtsls.before_init = function(init_params, config)
        local global_plugins = config.settings
          and config.settings.vtsls
          and config.settings.vtsls.tsserver
          and config.settings.vtsls.tsserver.globalPlugins

        if type(global_plugins) == "table" and #global_plugins > 0 then
          local root = config.root_dir
          local pkg = root and root ~= "" and read_package_json(root) or nil
          local filtered = {}

          for _, plugin in ipairs(global_plugins) do
            if type(plugin) == "table" and plugin_enabled_for_root(plugin.name, root, pkg) then
              filtered[#filtered + 1] = plugin
            end
          end

          config.settings = vim.deepcopy(config.settings)
          config.settings.vtsls.tsserver.globalPlugins = filtered
        end

        if prev_before_init then
          return prev_before_init(init_params, config)
        end
      end

      opts.servers.tsc = { enabled = true, mason = false }
      opts.setup = opts.setup or {}

      local setup_vtsls = opts.setup.vtsls
      opts.setup.vtsls = function(server, server_opts)
        server_opts.root_dir = attach_when(vim.lsp.config[server].root_dir, function(bufnr)
          return not uses_native_server(bufnr)
        end)

        if setup_vtsls then
          return setup_vtsls(server, server_opts)
        end
      end

      opts.setup.tsc = function(server, server_opts)
        local base = vim.lsp.config[server]
        server_opts.cmd = base.cmd
        server_opts.root_dir = attach_when(base.root_dir, uses_native_server)
      end
    end,
  },
}
