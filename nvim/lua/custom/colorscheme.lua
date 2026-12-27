local M = {}

-- Colorscheme helpers + terminal cursor fix. The colorscheme plugins are
-- installed by plugins/colorschemes.lua (vim.pack).

----------------------------------------------------------------------
-- Terminal cursor visibility (gruvbox)
--
-- gruvbox.nvim defines Cursor as bare reverse-video with no colors, so
-- the TUI never sets the terminal cursor color (no OSC 12) and the
-- cursor keeps whatever color ghostty last had — after a live
-- light/dark theme switch that can be cream-on-cream (invisible).
-- Give Cursor explicit per-background colors (the Gruvbox Material
-- cursor palette, matching ghostty's themes) so nvim owns the cursor
-- color in both modes and resets it on exit (OSC 112).
----------------------------------------------------------------------

local cursor_colors = {
  dark = { bg = '#d4be98', fg = '#282828' },
  light = { bg = '#654735', fg = '#fbf1c7' },
}

-- Only gruvbox needs that. Every other scheme leaves guicursor without a
-- highlight group, so the terminal's own cursor color applies.
local shapes = 'n-v-c-sm:block%s,i-ci-ve:ver25%s,r-cr-o:hor20%s,t:block-blinkon500-blinkoff500-TermCursor'
local owned = '-Cursor/lCursor'

vim.o.guicursor = shapes:format('', '', '')

vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('custom-cursor-color', { clear = true }),
  callback = function(event)
    if event.match ~= 'gruvbox' then
      vim.o.guicursor = shapes:format('', '', '')
      return
    end
    local c = cursor_colors[vim.o.background] or cursor_colors.dark
    vim.api.nvim_set_hl(0, 'Cursor', { bg = c.bg, fg = c.fg })
    vim.api.nvim_set_hl(0, 'lCursor', { link = 'Cursor' })
    vim.o.guicursor = shapes:format(owned, owned, owned)
  end,
})

-- Plain text takes the terminal's own foreground (ghostty fades it like Zed
-- does), so drop everforest's solid one wherever a group uses it.
vim.api.nvim_create_autocmd('ColorScheme', {
  pattern = 'everforest',
  group = vim.api.nvim_create_augroup('custom-terminal-fg', { clear = true }),
  callback = function()
    local plain = vim.api.nvim_get_hl(0, { name = 'Normal' }).fg
    for name, hl in pairs(vim.api.nvim_get_hl(0, {})) do
      if plain and hl.fg == plain and not hl.link then
        hl.fg = nil
        vim.api.nvim_set_hl(0, name, hl)
      end
    end
  end,
})

----------------------------------------------------------------------
-- Generic API (works with ANY theme)
----------------------------------------------------------------------

-- Safely apply a colorscheme
function M.apply(name)
  local ok = pcall(vim.cmd.colorscheme, name)
  if not ok then vim.notify('Colorscheme not found: ' .. name, vim.log.levels.ERROR) end
end

-- Convenience loader: vendor + variant
-- Example: M.set("catppuccin", "frappe")
--          M.set("tokyonight", "night")
function M.set(theme, variant)
  local scheme = variant and (theme .. '-' .. variant) or theme
  M.apply(scheme)
end

return M
