local ok, context = pcall(require, 'treesitter-context')
if not ok then return end

-- at most 3 lines of context so it never eats the window
context.setup { max_lines = 3 }

vim.keymap.set(
    'n',
    '[a',
    function() context.go_to_context(vim.v.count1) end,
    { silent = true, desc = 'Jump to context' }
)
