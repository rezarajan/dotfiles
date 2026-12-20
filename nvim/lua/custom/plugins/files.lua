-- File management: oil.nvim (edit directories like buffers) and yazi.nvim.
local gh = function(repo) return 'https://github.com/' .. repo end

-- If you want Yazi to replace netrw completely, set `open_for_directories = true`
-- below. netrw is disabled either way (must happen before it would load).
vim.g.loaded_netrwPlugin = 1

vim.pack.add {
  gh 'stevearc/oil.nvim',
  gh 'nvim-lua/plenary.nvim',
  { src = gh 'mikavilpas/yazi.nvim', version = vim.version.range '*' },
}

require('oil').setup {
  view_options = {
    -- Show files and directories that start with "."
    show_hidden = true,
    -- This function defines what is considered a "hidden" file
    is_hidden_file = function(name, _) return vim.startswith(name, '.') end,
    -- This function defines what will never be shown, even when `show_hidden` is set
    is_always_hidden = function(_, _) return false end,
    -- Sort file names in a more intuitive order for humans. Is less performant,
    -- so you may want to set to false if you work with large directories.
    natural_order = true,
    sort = {
      -- sort order can be "asc" or "desc"
      -- see :help oil-columns to see which columns are sortable
      { 'type', 'asc' },
      { 'name', 'asc' },
    },
  },
}

---@type YaziConfig | {}
require('yazi').setup {
  open_for_directories = false, -- set to true if you want Yazi to replace netrw/oil
  keymaps = {
    show_help = '<F1>',
  },
}
vim.keymap.set({ 'n', 'v' }, '<leader>-', '<cmd>Yazi<cr>', { desc = 'Open yazi at the current file' })
vim.keymap.set('n', '<leader>cw', '<cmd>Yazi cwd<cr>', { desc = "Open yazi at nvim's cwd" })
vim.keymap.set('n', '<C-Up>', '<cmd>Yazi toggle<cr>', { desc = 'Resume last yazi session' })
