local gh = function(repo) return 'https://github.com/' .. repo end

vim.pack.add {
  gh 'nvim-lua/plenary.nvim',
  { src = gh 'ThePrimeagen/harpoon', version = 'harpoon2' },
}

local harpoon = require 'harpoon'

harpoon:setup {
  settings = {
    save_on_toggle = true,
    sync_on_ui_close = true,
  },
}

harpoon:extend(require('harpoon.extensions').builtins.highlight_current_file())

harpoon:extend {
  UI_CREATE = function(cx)
    vim.keymap.set('n', '<C-v>', function() harpoon.ui:select_menu_item { vsplit = true } end, { buffer = cx.bufnr, desc = 'Open in vertical split' })
    vim.keymap.set('n', '<C-x>', function() harpoon.ui:select_menu_item { split = true } end, { buffer = cx.bufnr, desc = 'Open in horizontal split' })
    vim.keymap.set('n', '<C-t>', function() harpoon.ui:select_menu_item { tabedit = true } end, { buffer = cx.bufnr, desc = 'Open in tab' })
  end,
}

vim.keymap.set('n', '<leader>ma', function() harpoon:list():add() end, { desc = '[M]ark [A]dd file' })
vim.keymap.set('n', '<leader>mm', function() harpoon.ui:toggle_quick_menu(harpoon:list()) end, { desc = '[M]arks menu' })
vim.keymap.set('n', '<leader>mp', function() harpoon:list():prev() end, { desc = '[M]ark [P]revious' })
vim.keymap.set('n', '<leader>mn', function() harpoon:list():next() end, { desc = '[M]ark [N]ext' })
for i = 1, 4 do
  vim.keymap.set('n', '<leader>' .. i, function() harpoon:list():select(i) end, { desc = 'Harpoon file ' .. i })
end
