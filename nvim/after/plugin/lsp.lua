-- Language servers. The server definitions come from nvim-lspconfig, neovim
-- itself starts them (vim.lsp.enable). The built-in keys apply: K hover,
-- grn rename, gra code action, grr references, gri implementation, gO symbols,
-- [d ]d diagnostics, <C-w>d diagnostic float, <C-]> definition.
local servers = {
    -- name in nvim-lspconfig = the program it runs
    -- TypeScript 7's own server (tsc --lsp); mise/config.toml installs it globally
    tsc = 'tsc',
    lua_ls = 'lua-language-server', -- Brewfile
    basedpyright = 'basedpyright-langserver', -- Brewfile (uv)
    rust_analyzer = 'rust-analyzer', -- rustup component add rust-analyzer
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

-- only what is installed on this machine, so a missing server is not an error
for name, bin in pairs(servers) do
    if vim.fn.executable(bin) == 1 then vim.lsp.enable(name) end
end

-- show the message next to the line (off by default since nvim 0.11), worst first
vim.diagnostic.config { virtual_text = true, severity_sort = true }
