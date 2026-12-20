-- Colorschemes. auto-dark-mode.lua picks one per light/dark mode; everything
-- else here is installed so it can be swapped in with `:colorscheme`.
local gh = function(repo) return 'https://github.com/' .. repo end

vim.pack.add {
  { src = gh 'catppuccin/nvim', name = 'catppuccin' },
  { src = gh 'ellisonleao/gruvbox.nvim', name = 'gruvbox' },
  { src = gh 'rose-pine/neovim', name = 'rose-pine' },
  gh 'sainnhe/everforest',
}
-- tokyonight is installed and set up by kickstart itself (init.lua)

require('catppuccin').setup {
  float = {
    transparent = false, -- enable transparent floating windows
    solid = false, -- use solid styling for floating windows, see |winborder|
  },
}
require('rose-pine').setup {}

-- one colorscheme, light/dark follows 'background'
vim.g.everforest_background = 'medium' -- matches ghostty "Med" + the desktop theme
vim.g.everforest_better_performance = 1
