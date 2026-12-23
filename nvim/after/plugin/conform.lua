-- Format on save with conform.nvim. A formatter that is not installed is skipped
-- silently, so a fresh machine opens and saves files without errors.
local ok, conform = pcall(require, 'conform')
if not ok then return end

-- Runs before require_cwd, so work out the formatter's own cwd first (the dir holding a
-- prettier config): with none, prettier will not run and nobody should be asked about it.
-- Otherwise the buffer's project must be trusted, and so must the config dir when it lies
-- outside that project (its config and plugins load from there).
local function trusted_project(self, ctx)
    local prettier_cwd = require('conform.formatters.prettierd').cwd(self, ctx)
    if not prettier_cwd then return false end
    local ok_trust, trust = pcall(require, 'yogan.trust')
    if not ok_trust then return false end
    return trust.ensure_buf(ctx.buf, prettier_cwd)
end

-- prettierd keeps a daemon per project (fast); plain prettier is the fallback
local prettier = { 'prettierd', 'prettier', stop_after_first = true }

-- filetypes prettier owns: on save the LSP never formats these (see format_on_save)
local prettier_fts = {}
for _, ft in ipairs { 'javascript', 'typescript', 'javascriptreact', 'typescriptreact', 'vue', 'json', 'jsonc', 'yaml', 'markdown', 'css', 'scss', 'html' } do
    prettier_fts[ft] = true
end

conform.setup {
    formatters_by_ft = {
        javascript = prettier,
        typescript = prettier,
        javascriptreact = prettier,
        typescriptreact = prettier,
        vue = prettier,
        json = prettier,
        jsonc = prettier,
        yaml = prettier,
        markdown = prettier,
        css = prettier,
        scss = prettier,
        html = prettier,
        rust = { 'rustfmt' },
        sh = { 'shfmt' },
        bash = { 'shfmt' },
        python = { 'ruff_format' },
        lua = { 'stylua' },
    },
    -- require_cwd: prettier runs only when a prettier config (.prettierrc*, prettier.config.*
    -- or a "prettier" key in package.json) is found upward from the file. In a repo without
    -- one nothing reformats web files on save, so no whole-file diffs in other people's code.
    -- condition: prettier loads the project's config, plugins and node_modules/.bin/prettier,
    -- which is the project's code, so it runs only in a trusted project (yogan/trust.lua).
    -- command: conform prefers <project>/node_modules/.bin/<name>; the global binary is used
    -- instead, so the clone's own executable is never launched (prettier still loads the
    -- project's config and plugins, which is what the trust check above is for).
    formatters = {
        prettier = { command = 'prettier', require_cwd = true, condition = trusted_project },
        prettierd = { command = 'prettierd', require_cwd = true, condition = trusted_project },
    },
    -- format on save with whatever formatter is installed; <leader>tf toggles it
    -- globally, :let b:disable_autoformat = 1 per buffer. Prettier filetypes never fall
    -- back to the LSP on save (that is the whole-file rewrite above); other filetypes do.
    -- timeout 3000: a cold prettierd start through the mise shim is slower than 1s.
    -- quiet: no "formatter not found" notification when nothing is installed.
    format_on_save = function(bufnr)
        if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then return end
        local lsp_format = prettier_fts[vim.bo[bufnr].filetype] and 'never' or 'fallback'
        return { timeout_ms = 3000, lsp_format = lsp_format, quiet = true }
    end,
}

-- explicit user action: may use the LSP when no formatter applies
vim.keymap.set('n', '<leader>cf', function() conform.format { lsp_format = 'fallback' } end, { desc = 'Format file' })

vim.keymap.set('n', '<leader>tf', function()
    vim.g.disable_autoformat = not vim.g.disable_autoformat
    vim.notify('Format on save ' .. (vim.g.disable_autoformat and 'disabled' or 'enabled'))
end, { desc = 'Toggle format on save' })
