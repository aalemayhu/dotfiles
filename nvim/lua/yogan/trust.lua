-- Project trust for tools that execute a repository's own code.
--
-- A cloned repo's eslint.config.js, its eslint plugins, .prettierrc.js, prettier
-- plugins and node_modules/.bin/* are all code. Opening or saving a file there would run
-- them (eslint LSP on open, prettier on save). So those two are gated: they start only in
-- a project root you trusted. Trust is stored in Neovim's own database (vim.secure,
-- $XDG_STATE_HOME/nvim/trust), keyed by the project root (git root, else the file's folder).
--
-- To trust a project: answer the prompt that appears on the first eslint/prettier use, or
-- run :ProjectTrust. :ProjectDistrust revokes it, :ProjectTrustStatus shows the state.
local M = {}

local cache = {} -- root -> boolean, cleared whenever trust changes
local asked = {} -- roots the prompt was already shown for in this session

---@param bufnr integer
---@return string? root git root of the buffer's file, else its folder; nil for nameless buffers
function M.root(bufnr)
    local name = vim.api.nvim_buf_get_name(bufnr)
    if name == '' then return nil end
    return vim.fs.root(name, '.git') or vim.fs.dirname(name)
end

-- vim.secure.read() would prompt, so read the database file instead: a directory that
-- was allowed has the hash 'directory' (denied ones have '!').
---@param root string?
---@return boolean
function M.is_trusted(root)
    if not root then return false end
    local real = vim.uv.fs_realpath(root)
    if not real then return false end
    if cache[real] ~= nil then return cache[real] end
    local trusted = false
    local f = io.open(vim.fn.stdpath('state') .. '/trust', 'r')
    if f then
        for line in f:lines() do
            local hash, path = line:match('^(%S+) (.+)$')
            if path == real and hash == 'directory' then trusted = true end
        end
        f:close()
    end
    cache[real] = trusted
    return trusted
end

-- Re-fire FileType for the loaded buffers of a project so vim.lsp.enable() attaches the
-- servers that were refused before, without reopening the files.
local function retrigger(root)
    for _, b in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(b) and vim.bo[b].filetype ~= '' and M.root(b) == root then
            vim.api.nvim_exec_autocmds('FileType', { buffer = b })
        end
    end
end

---@param root string?
---@param on_trusted? fun() called after the user allowed the project at the prompt
---@return boolean trusted
function M.ensure(root, on_trusted)
    if not root then return false end
    if M.is_trusted(root) then return true end
    -- headless runs have nobody to ask; each root is asked once per session
    if #vim.api.nvim_list_uis() == 0 or asked[root] then return false end
    asked[root] = true
    vim.schedule(function()
        if vim.secure.read(root) then
            cache = {}
            if on_trusted then on_trusted() end
        end
    end)
    return false
end

---@param bufnr integer
---@return boolean
function M.ensure_buf(bufnr)
    local root = M.root(bufnr)
    return M.ensure(root, function() retrigger(root) end)
end

local function current_root()
    local root = M.root(0)
    if not root then vim.notify('Project trust: this buffer has no file', vim.log.levels.WARN) end
    return root
end

vim.api.nvim_create_user_command('ProjectTrust', function()
    local root = current_root()
    if not root then return end
    vim.secure.trust { action = 'allow', path = root }
    cache = {}
    vim.notify('Trusted ' .. root)
    retrigger(root)
end, { desc = 'Trust this project (eslint, prettier may run its code)' })

vim.api.nvim_create_user_command('ProjectDistrust', function()
    local root = current_root()
    if not root then return end
    vim.secure.trust { action = 'remove', path = root }
    cache = {}
    asked[root] = nil
    for _, client in ipairs(vim.lsp.get_clients { name = 'eslint' }) do
        local dir = client.config.root_dir
        if dir and (dir == root or vim.startswith(dir, root .. '/')) then
            client:stop()
        end
    end
    vim.notify('Distrusted ' .. root)
end, { desc = 'Remove trust for this project, stop its eslint' })

vim.api.nvim_create_user_command('ProjectTrustStatus', function()
    local root = M.root(0)
    vim.notify(('%s: %s'):format(root or '(no file)', M.is_trusted(root) and 'trusted' or 'untrusted'))
end, { desc = 'Show whether this project is trusted' })

return M
