-- You can add your own plugins here or in other files in this directory!
--  I promise not to create any merge conflicts in this directory :)
--
-- See the kickstart.nvim README for more information
--
-- CUSTOM: upstream's version of this file scans the directory in an unspecified
-- order. Several of ours depend on each other (auto-dark-mode applies a
-- colorscheme, iron asks venv-selector for the interpreter, aerial registers a
-- telescope extension), so the order is spelled out here instead. A new file in
-- this directory must be listed below to load. See CUSTOMIZING.md.
local modules = {
  'colorschemes', -- before auto-dark-mode, which applies one
  'auto-dark-mode',
  'snacks-image',
  'files', -- oil.nvim, yazi.nvim
  'smart-splits',
  'harpoon',
  'aerial',
  'render-markdown',
  'python-venv', -- before iron
  'iron',
  'phpactor',
}

for _, module in ipairs(modules) do
  require('custom.plugins.' .. module)
end
