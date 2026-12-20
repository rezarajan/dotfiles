-- Split navigation/resizing that also crosses into zellij/terminal panes.
-- The keymaps live in custom/keymaps.lua so they can be reloaded with :luafile.
vim.pack.add {
  { src = 'https://github.com/mrjones2014/smart-splits.nvim', version = vim.version.range '>=1.0.0' },
}
require('smart-splits').setup {
  resize = { amount = 3 },
  move = { at_edge = 'stop' },
}
