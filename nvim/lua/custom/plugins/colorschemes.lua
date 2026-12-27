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
-- Same surface as the terminal: ghostty's everforest-soft-* themes have these
-- exact 'soft' backgrounds, and leaving nvim's background unset lets the
-- terminal's translucency and blur show through.
vim.g.everforest_background = 'soft'
vim.g.everforest_transparent_background = 2
vim.g.everforest_better_performance = 1
