-- Aerial.nvim - Code outline sidebar with hierarchical symbol tree
-- Shows class methods, nested functions, and proper object structure.
-- Needs treesitter and telescope, which kickstart's init.lua installs first.
vim.pack.add { 'https://github.com/stevearc/aerial.nvim' }

require('aerial').setup {
  -- Display settings
  layout = {
    max_width = { 40, 0.2 },
    width = nil,
    min_width = 20,
    default_direction = 'prefer_right',
    placement = 'edge',
  },

  -- Show symbols
  show_guides = true,
  guides = {
    mid_item = '├─',
    last_item = '└─',
    nested_top = '│ ',
    whitespace = '  ',
  },

  -- Filter which symbols to show
  filter_kind = {
    'Class',
    'Constructor',
    'Enum',
    'Function',
    'Interface',
    'Module',
    'Method',
    'Struct',
  },

  -- Highlight the symbol under cursor
  highlight_on_hover = true,
  highlight_on_jump = 300,

  on_attach = function(bufnr)
    -- Jump forward/backward with '{' and '}'
    vim.keymap.set('n', '{', '<cmd>AerialPrev<CR>', { buffer = bufnr, desc = 'Aerial: Previous symbol' })
    vim.keymap.set('n', '}', '<cmd>AerialNext<CR>', { buffer = bufnr, desc = 'Aerial: Next symbol' })
  end,
}
require('telescope').load_extension 'aerial'

vim.keymap.set('n', '<leader>a', '<cmd>AerialToggle!<CR>', { desc = '[A]erial outline toggle' })
vim.keymap.set('n', '<leader>oa', '<cmd>Telescope aerial<CR>', { desc = '[O]utline [A]erial (Telescope)' })
vim.keymap.set('n', '<leader>on', '<cmd>AerialNavToggle<CR>', { desc = '[O]utline [N]avigation float' })
vim.keymap.set('n', '<leader>sa', '<cmd>Telescope aerial<CR>', { desc = '[S]earch [A]erial symbols' })
