local ok, guess_indent = pcall(require, 'guess-indent')
if not ok then return end

-- commit messages, prose and plain text keep their own indentation
guess_indent.setup { filetype_exclude = { 'gitcommit', 'markdown', 'text' } }
