-- Completion menu (LSP, buffer words, paths, snippets). <C-n>/<C-p> move,
-- <C-y> accepts, <C-e> closes, <C-space> opens it or shows the docs.
local ok, blink = pcall(require, 'blink.cmp')
if not ok then return end

blink.setup {
    keymap = { preset = 'default' },
    completion = { documentation = { auto_show = true, auto_show_delay_ms = 300 } },
    signature = { enabled = true },
    -- the command line keeps <C-p>/<C-n> for history (keymaps.lua)
    cmdline = { enabled = false },
}
