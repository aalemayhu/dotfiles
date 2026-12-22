if vim.b.yogan_ftplugin_trouble_done then return end
vim.b.yogan_ftplugin_trouble_done = true

-- the Trouble list is a narrow panel: a column marker only draws a stray line in it.
-- (filetype is lowercase 'trouble'; the old Trouble.lua never loaded.) trouble.nvim sets
-- the filetype before the buffer has a window, so a plain opt_local here would hit
-- whatever window is current; apply it to the windows that show the buffer once they exist.
local buf = vim.api.nvim_get_current_buf()
vim.schedule(function()
    if not vim.api.nvim_buf_is_valid(buf) then return end
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        vim.wo[win].colorcolumn = ''
    end
end)
