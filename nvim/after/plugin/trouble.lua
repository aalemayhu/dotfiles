local ok, trouble = pcall(require, 'trouble')
if not ok then return end

trouble.setup { padding = false }

vim.keymap.set(
    'n',
    '<leader>xx',
    '<cmd>Trouble diagnostics toggle<cr>',
    { silent = true, desc = 'Trouble: workspace diagnostics' }
)
vim.keymap.set(
    'n',
    '<leader>xd',
    '<cmd>Trouble diagnostics toggle filter.buf=0<cr>',
    { silent = true, desc = 'Trouble: document mode' }
)

-- Different from <leader>x? scheme, instead similar to LSP's gr (go to refs)
vim.keymap.set('n', 'gR', '<cmd>Trouble lsp_references toggle<cr>', { silent = true, desc = 'Trouble: LSP references' })
