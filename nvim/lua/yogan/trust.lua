-- Project trust for tools that execute a repository's own code.
--
-- A cloned repo's eslint.config.js, its eslint plugins, .prettierrc.js, prettier
-- plugins and node_modules/.bin/* are all code. Opening or saving a file there would run
-- them (eslint LSP on open, prettier on save). So those two are gated: they start only in
-- a project root you trusted. Trust is stored in Neovim's own database (vim.secure,
-- $XDG_STATE_HOME/nvim/trust), keyed by the project root (git root, else the file's folder).
--
-- To trust a project: type "trust" at the prompt that appears on the first eslint/prettier
-- use in a project that has their config, or run :ProjectTrust. :ProjectDistrust revokes it, :ProjectTrustStatus shows the state.
local M = {}

local cache = {} -- realpath -> boolean, cleared whenever the trust file changes
local cache_stamp -- mtime of the trust file when cache was filled
local asked = {} -- roots already asked (or refused with "Not now") in this session

---@param bufnr integer
---@return string? root git root of the buffer's file, else its folder; nil for nameless buffers
function M.root(bufnr)
    local name = vim.api.nvim_buf_get_name(bufnr)
    if name == '' then return nil end
    return vim.fs.root(name, '.git') or vim.fs.dirname(name)
end

local function trust_file() return vim.fn.stdpath('state') .. '/trust' end

local function stamp()
    local st = vim.uv.fs_stat(trust_file())
    return st and (st.mtime.sec .. '.' .. st.mtime.nsec) or ''
end

-- vim.secure.read() would prompt, so read the database file instead: a directory that
-- was allowed has the hash 'directory' (denied ones have '!'). The file is re-read when
-- its mtime changes, so trust granted in another Neovim or with :trust is seen here too.
---@param root string?
---@return boolean
function M.is_trusted(root)
    if not root then return false end
    local real = vim.uv.fs_realpath(root)
    if not real then return false end
    local now = stamp()
    if now ~= cache_stamp then
        cache, cache_stamp = {}, now
    end
    if cache[real] ~= nil then return cache[real] end
    local trusted = false
    local f = io.open(trust_file(), 'r')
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

---@param dir string
---@param root string
local function is_under(dir, root) return dir == root or vim.startswith(dir, root .. '/') end

-- Re-fire FileType for the loaded buffers inside a trusted folder so vim.lsp.enable()
-- attaches the servers that were refused before, without reopening the files.
local function retrigger(root)
    local real = vim.uv.fs_realpath(root)
    for _, b in ipairs(vim.api.nvim_list_bufs()) do
        local broot = vim.api.nvim_buf_is_loaded(b) and vim.bo[b].filetype ~= '' and M.root(b)
        local breal = broot and vim.uv.fs_realpath(broot)
        if real and breal and is_under(breal, real) then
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
        -- keys typed meanwhile must not answer the question
        while vim.fn.getchar(0) ~= 0 do end
        -- a single-key answer could be hit by accident while typing; a typed word cannot
        local msg = "Run this project's own eslint and prettier (their configs and plugins are code from the repo)?\n" .. root
        -- Ctrl-C raises "Keyboard interrupt"; Esc returns cancelreturn. Both mean not now.
        local pok, answer = pcall(vim.fn.input, {
            prompt = msg .. '\nType "trust" and Enter to allow, anything else to skip: ',
            cancelreturn = '',
        })
        if pok and vim.trim(answer) == 'trust' then
            vim.secure.trust { action = 'allow', path = root }
            cache_stamp = nil
            vim.notify('Trusted ' .. root .. ': eslint starts now; save again to format.')
            if on_trusted then on_trusted() end
        else
            -- never written to the database: "not now" lasts for this session only
            vim.notify('Not trusted: ' .. root .. ' (:ProjectTrust to change)')
        end
    end)
    return false
end

-- The buffer's project root must be trusted; so must `extra` (the root eslint resolved, or
-- the prettier config dir) when it lies outside that root.
---@param bufnr integer
---@param extra? string
---@return boolean
function M.ensure_buf(bufnr, extra)
    local root = M.root(bufnr)
    if not root then return false end
    local function retry() retrigger(root) end
    if not M.ensure(root, retry) then return false end
    local real, xreal = vim.uv.fs_realpath(root), extra and vim.uv.fs_realpath(extra)
    if xreal and real and not is_under(xreal, real) then
        return M.ensure(extra, function() retrigger(extra) retry() end)
    end
    return true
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
    cache_stamp = nil
    vim.notify('Trusted ' .. root)
    retrigger(root)
end, { desc = 'Trust this project (eslint, prettier may run its code)' })

vim.api.nvim_create_user_command('ProjectDistrust', function()
    local root = current_root()
    if not root then return end
    vim.secure.trust { action = 'remove', path = root }
    cache_stamp = nil
    asked[root] = nil
    local real = vim.uv.fs_realpath(root)
    for _, client in ipairs(vim.lsp.get_clients { name = 'eslint' }) do
        local stop = client.config.root_dir and real and is_under(vim.uv.fs_realpath(client.config.root_dir) or '', real)
        for buf in pairs(client.attached_buffers) do
            local broot = M.root(buf)
            if broot and vim.uv.fs_realpath(broot) == real then stop = true end
        end
        if stop then client:stop() end
    end
    vim.notify('Distrusted ' .. root)
end, { desc = 'Remove trust for this project, stop its eslint' })

vim.api.nvim_create_user_command('ProjectTrustStatus', function()
    local root = M.root(0)
    vim.notify(('%s: %s'):format(root or '(no file)', M.is_trusted(root) and 'trusted' or 'untrusted'))
end, { desc = 'Show whether this project is trusted' })

return M
