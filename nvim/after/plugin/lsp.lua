-- Language servers. The server definitions come from nvim-lspconfig, neovim
-- itself starts them (vim.lsp.enable). The built-in keys apply: K hover,
-- grn rename, gra code action, grr references, gri implementation, gO symbols,
-- [d ]d diagnostics, <C-w>d diagnostic float, <C-]> definition.
local servers = {
    -- name in nvim-lspconfig = the program it runs
    -- TypeScript 7's own server (tsc --lsp); mise/config.toml installs it globally.
    -- It serves .ts/.tsx/.js/.jsx; .vue files are served by vue_ls + vtsls below.
    tsc = 'tsc',
    lua_ls = 'lua-language-server', -- Brewfile
    basedpyright = 'basedpyright-langserver', -- Brewfile (uv)
    rust_analyzer = 'rust-analyzer', -- rustup component add rust-analyzer
    -- npm: vscode-langservers-extracted (mise/config.toml)
    eslint = 'vscode-eslint-language-server',
    jsonls = 'vscode-json-language-server',
    cssls = 'vscode-css-language-server',
    html = 'vscode-html-language-server',
    -- npm (mise/config.toml)
    yamlls = 'yaml-language-server',
    bashls = 'bash-language-server', -- shellcheck from the Brewfile gives its diagnostics
}

-- make lua_ls understand the nvim config: LuaJIT, the `vim` global, the runtime's types
vim.lsp.config('lua_ls', {
    settings = {
        Lua = {
            runtime = { version = 'LuaJIT' },
            diagnostics = { globals = { 'vim' } },
            workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
            telemetry = { enable = false },
        },
    },
})

-- ESLint loads the project's eslint.config.js and plugins, which is the project's code.
-- It starts only in a trusted project (:ProjectTrust, see yogan/trust.lua), and always
-- from the global server: lspconfig would prefer the repo's node_modules/.bin copy.
local has_trust, trust = pcall(require, 'yogan.trust')
local eslint_root_dir = vim.lsp.config.eslint and vim.lsp.config.eslint.root_dir
if has_trust and type(eslint_root_dir) == 'function' then
    vim.lsp.config('eslint', {
        cmd = function(dispatchers)
            return vim.lsp.rpc.start({ 'vscode-eslint-language-server', '--stdio' }, dispatchers)
        end,
        root_dir = function(bufnr, on_dir)
            eslint_root_dir(bufnr, function(dir)
                if trust.ensure_buf(bufnr) then on_dir(dir) end
            end)
        end,
        handlers = {
            -- lspconfig's handler approves every "run eslint here?" question. That is fine
            -- now: the project is already trusted by the time the server is running.
            ['eslint/confirmESLintExecution'] = function(_, result)
                if not result then return end
                return 4 -- approved
            end,
        },
    })
end

-- keep the key order of the file (no "keys must be sorted" warnings)
local yaml_settings = { keyOrdering = false }

-- SchemaStore gives package.json, tsconfig.json, CI files, ... schema-aware completion.
-- yamlls would fetch its own catalog, so that one is switched off in favour of the plugin's.
local has_schemastore, schemastore = pcall(require, 'schemastore')
if has_schemastore then
    vim.lsp.config('jsonls', {
        settings = { json = { schemas = schemastore.json.schemas(), validate = { enable = true } } },
    })
    yaml_settings.schemaStore = { enable = false, url = '' }
    yaml_settings.schemas = schemastore.yaml.schemas()
end

vim.lsp.config('yamlls', {
    settings = { yaml = yaml_settings },
})

-- only what is installed on this machine, so a missing server is not an error
for name, bin in pairs(servers) do
    if vim.fn.executable(bin) == 1 then vim.lsp.enable(name) end
end

-- Vue single-file components: vue_ls (hybrid mode) handles the template/style parts and
-- asks a TypeScript server for the script parts. The tsc server (TypeScript 7) cannot load
-- tsserver plugins, so vtsls runs for .vue files only, with @vue/typescript-plugin loaded.
-- .ts files never reach vtsls: its filetypes are restricted to vue.
local function vue_plugin_dir()
    if vim.fn.executable('mise') ~= 1 then return nil end
    local ok, out = pcall(
        function() return vim.system({ 'mise', 'where', 'npm:@vue/language-server' }, { text = true }):wait() end
    )
    if not ok or out.code ~= 0 then return nil end
    -- the mise install is a symlinked store: tsserver finds @vue/typescript-plugin
    -- as a sibling only from the real path of the package directory
    local dir = vim.fs.joinpath(vim.trim(out.stdout), 'node_modules', '@vue', 'language-server')
    return vim.uv.fs_realpath(dir)
end

if vim.fn.executable('vtsls') == 1 and vim.fn.executable('vue-language-server') == 1 then
    -- nil until the first .vue file; then 'enabled' (vim.lsp.enable attaches to every later
    -- .vue buffer by itself) or 'failed' (warned once, retried never)
    local vue_state = nil
    -- resolved when the first .vue file opens, so every other startup pays nothing
    vim.api.nvim_create_autocmd('FileType', {
        group = vim.api.nvim_create_augroup('yogan_vue_lsp', { clear = true }),
        pattern = 'vue',
        callback = function()
            if vue_state then return end
            local location = vue_plugin_dir()
            if not location then
                vue_state = 'failed'
                vim.notify('Vue LSP: could not resolve npm:@vue/language-server with mise; vue_ls/vtsls not started', vim.log.levels.WARN)
                return
            end
            vim.lsp.config('vtsls', {
                filetypes = { 'vue' },
                settings = {
                    vtsls = {
                        tsserver = {
                            globalPlugins = {
                                {
                                    name = '@vue/typescript-plugin',
                                    location = location,
                                    languages = { 'vue' },
                                    configNamespace = 'typescript',
                                    enableForWorkspaceTypeScriptVersions = true,
                                },
                            },
                        },
                    },
                },
            })
            vim.lsp.enable('vtsls')
            vim.lsp.enable('vue_ls')
            vue_state = 'enabled'
        end,
    })
end

-- show the message next to the line (off by default since nvim 0.11), worst first
vim.diagnostic.config { virtual_text = true, severity_sort = true }
