-- Off by default; toggle per buffer with <leader>Mr.
-- Needs treesitter and mini.nvim, which kickstart's init.lua installs first.
vim.pack.add { 'https://github.com/MeanderingProgrammer/render-markdown.nvim' }

require('render-markdown').setup {
  enabled = false,
  file_types = { 'markdown' },
  pipe_table = {
    style = 'full',
  },
  code = {
    border = 'thin',
    language_icon = true,
    language_name = true,
  },
}

vim.keymap.set('n', '<leader>Mr', function() require('render-markdown').buf_toggle() end, { desc = '[M]arkdown [R]ender toggle' })
vim.keymap.set('n', '<leader>Mp', function() require('render-markdown').preview() end, { desc = '[M]arkdown [P]review split' })
