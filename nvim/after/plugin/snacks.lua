-- Only the modules that do not overlap with telescope / ibl / alpha.
require('snacks').setup {
    bigfile = { enabled = true }, -- disable heavy features on huge files
    quickfile = { enabled = true }, -- render the first file before plugins load
    notifier = { enabled = true }, -- nicer vim.notify popups
    input = { enabled = true }, -- nicer vim.ui.input (e.g. the :Jira prompts)
    words = { enabled = true }, -- highlight/jump between LSP references
    rename = { enabled = true },
    gitbrowse = { enabled = true },
    scratch = { enabled = true },
    lazygit = { enabled = true },
}

local snacks = require('snacks')

-- buffers (replaces the old close-buffers maps)
vim.keymap.set('n', '<leader>bd', function() snacks.bufdelete() end, { desc = 'Delete buffer' })
vim.keymap.set('n', '<leader>bo', function() snacks.bufdelete.other() end, { desc = 'Delete other buffers' })

-- jump between references of the word under cursor. Mapped per buffer, and only when an
-- LSP client can highlight references, so ]] and [[ keep their built-in section motions
-- in buffers without one (markdown, help, plain text).
vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('yogan_snacks_words', { clear = true }),
    callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if not client or not client:supports_method('textDocument/documentHighlight') then return end
        vim.keymap.set('n', ']]', function() snacks.words.jump(vim.v.count1) end, { buffer = args.buf, desc = 'Next reference' })
        vim.keymap.set('n', '[[', function() snacks.words.jump(-vim.v.count1) end, { buffer = args.buf, desc = 'Previous reference' })
    end,
})

-- git
vim.keymap.set({ 'n', 'v' }, '<leader>go', function() snacks.gitbrowse() end, { desc = 'git: open in browser' })
if vim.fn.executable('lazygit') == 1 then
    vim.keymap.set('n', '<leader>gL', function() snacks.lazygit() end, { desc = 'git: lazygit' })
end

-- scratch buffer
vim.keymap.set('n', '<leader>.', function() snacks.scratch() end, { desc = 'Scratch buffer' })
