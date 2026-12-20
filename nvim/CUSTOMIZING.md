# Customizing this Neovim config

This directory is a **vendored copy of [kickstart.nvim]**, plus our customizations.
It is not a git submodule or subtree. Upstream changes come in through a three-way merge
(`scripts/sync-kickstart.sh`), and `~/.config/nvim` is a link to this directory, so edits
apply on the next launch.

[kickstart.nvim]: https://github.com/nvim-lua/kickstart.nvim

Requires **Neovim ≥ 0.12** (plugins use the built-in `vim.pack`); this repo runs 0.13.

## Layout

```
nvim/
├── init.lua                  kickstart's init.lua, plus five small CUSTOM hooks (below)
├── nvim-pack-lock.json       vim.pack lockfile: exact plugin revisions (tracked)
├── .kickstart-upstream       the kickstart.nvim commit this copy was last synced to
├── lua/
│   ├── kickstart/            kickstart's optional example plugins (unmodified)
│   └── custom/               OURS; upstream never touches lua/custom/
│       ├── options.lua       option overrides (loaded after kickstart's options)
│       ├── keymaps.lua       keymap additions (loaded after kickstart's keymaps)
│       ├── coding-keymaps.lua  LSP symbols, diagnostics, LSP/UI inspection
│       ├── colorscheme.lua   colorscheme helpers + terminal-cursor fix
│       ├── tabline.lua       native tabline with icons
│       └── plugins/
│           ├── init.lua      loads the files below IN ORDER (edit the list to add one)
│           ├── colorschemes.lua     catppuccin, gruvbox, rose-pine, everforest
│           ├── auto-dark-mode.lua   follows the desktop light/dark mode
│           ├── snacks-image.lua     inline images / mermaid in markdown
│           ├── files.lua            oil.nvim + yazi.nvim
│           ├── smart-splits.lua     split navigation/resizing (keys in keymaps.lua)
│           ├── harpoon.lua          file marks (<leader>m…, <leader>1-4)
│           ├── aerial.lua           code outline
│           ├── render-markdown.lua  rendered markdown (toggle <leader>Mr)
│           ├── python-venv.lua      venv-selector
│           ├── iron.lua             REPLs (<space>r…)
│           └── phpactor.lua
```

### The CUSTOM hooks in `init.lua`

Everything else in `init.lua` is upstream's text. Each hook is marked `CUSTOM` or sits
under a `Load custom …` heading, so it is easy to spot in a merge:

1. `require 'custom.options'`, right after SECTION 1 (options)
2. `<Esc>` clears multicursors as well as the search highlight (see *Neovim 0.13 keymaps*)
3. `require 'custom.keymaps'` and `require('custom.coding-keymaps').setup()`, right after
   SECTION 2 (keymaps)
4. which-key groups `<leader>T` (tabs), `<leader>M` (markdown), `<leader>m` (marks)
5. `require 'custom.plugins'`, enabled in SECTION 10

## Adding a plugin

Plugins use Neovim's built-in package manager, [`vim.pack`](https://neovim.io/doc/user/pack.html#vim.pack).
There is no lazy.nvim; kickstart dropped it in 2026. A plugin file installs the plugin,
sets it up and maps its keys at top level:

```lua
-- lua/custom/plugins/foo.lua
vim.pack.add { 'https://github.com/someone/foo.nvim' }
-- pin a branch/tag/range:  { src = '…', version = 'v2' }  or  vim.version.range '1.*'
require('foo').setup { … }
vim.keymap.set('n', '<leader>f', function() require('foo').go() end, { desc = '…' })
```

Then add `'foo'` to the list in `lua/custom/plugins/init.lua`. Upstream's loader scans
the directory in no particular order, but several of ours depend on each other, so the
order is explicit.

Moving from lazy.nvim specs: `opts` becomes `setup(opts)`, `keys` becomes plain
`vim.keymap.set`, `branch`/`version` becomes `version`, and `dependencies` becomes
"add it in this file or in an earlier one". Plugins kickstart installs itself (telescope,
treesitter, mini.nvim, …) are available to every custom file, since custom plugins load last.

Day to day:

| | |
| --- | --- |
| update all plugins | `:lua vim.pack.update()` (review, then `:write` to apply) |
| see pending updates | `:lua vim.pack.update(nil, { offline = true })` |
| remove a plugin | delete its file, then `:lua vim.pack.del { 'name' }` |

Updates rewrite `nvim-pack-lock.json`; commit it. On a new machine the first launch
installs exactly the locked revisions. Plugins live in `~/.local/share/nvim/site/pack/core/opt/`.
The old `~/.local/share/nvim/lazy/` directory is unused and can be deleted.

## Updating from kickstart.nvim

```bash
cd ~/git/dotfiles
scripts/sync-kickstart.sh          # or: scripts/sync-kickstart.sh <upstream rev>
```

The script:

1. adds the `kickstart-nvim` remote if it is missing and fetches it (`jj git fetch --remote kickstart-nvim`)
2. lists the upstream commits since `nvim/.kickstart-upstream`
3. for each upstream file, merges the changes *base → upstream* into our copy with
   `git merge-file`, so our edits survive
4. applies clean merges. A conflicted merge goes to `<file>.kickstart-merge` with
   conflict markers and is **never** written over the live file, because `~/.config/nvim`
   points here and conflict markers would stop Neovim starting
5. moves `.kickstart-upstream` forward only when nothing conflicted

To resolve a conflict: edit `<file>.kickstart-merge`, move it over the original, then run
`git rev-parse kickstart-nvim/master > nvim/.kickstart-upstream`. A heavily restructured
upstream `init.lua` (the 2026 vim.pack migration was one) is easier to rebuild by hand:
take upstream's file and re-apply the five CUSTOM hooks above. That is how this copy was made.

Then check it and commit:

```bash
nvim --headless +qa                       # must start without errors
jj commit -m 'chore(nvim): sync kickstart.nvim to <short rev>'
```

The remote by hand, if you ever need it:

```bash
jj git remote add kickstart-nvim https://github.com/nvim-lua/kickstart.nvim.git
jj git fetch --remote kickstart-nvim
git log --oneline "$(cat nvim/.kickstart-upstream)..kickstart-nvim/master"   # what's new
git diff "$(cat nvim/.kickstart-upstream)" kickstart-nvim/master -- init.lua  # upstream's diff
```

## Neovim 0.13 keymaps

Neovim keeps adding default mappings, and a config written for an older version can
silently shadow them. Kickstart had not adapted to these as of the last sync, so we handle
them ourselves:

| Key | Neovim default | What we do |
| --- | --- | --- |
| `<C-l>` | `CTRL-L-default`: nohlsearch, diffupdate **and clear multicursors** (0.13) | `<C-l>` is window navigation (kickstart, smart-splits). `<Esc>` in normal mode does the full default job, so it ends a multicursor session |
| `[d` / `]d` | jump to diagnostic (0.11) | no override (the old ones used deprecated `goto_prev/next`); kickstart's `jump.on_jump` opens the float |
| `[t` / `]t` | `:tprevious` / `:tnext` (0.11) | no override; tabs use `gt`/`gT` (count works: `3gt`) or `<leader>T…` |
| `gt` / `gT` | next/previous tab, with count | no override (the old `<cmd>tabnext` lost the count) |
| `]c` / `[c` | next/previous diff hunk | no override; gitsigns maps them to git hunks in git buffers |
| `<leader>sc` | kickstart: search commands | LSP "search classes" moved to `<leader>sC` |

`:LspInfo`, `:LspLog` and `:LspRestart` were removed from nvim-lspconfig; `<leader>li`,
`<leader>ll` and `<leader>lr` now use `:checkhealth vim.lsp`, the LSP log and `:lsp restart`.

oil.nvim replaces Neovim's built-in directory browser (`<Plug>(nvim-dir-*)`) on purpose,
just as it replaced netrw.

**Auditing after a Neovim upgrade:** compare `nvim --clean` mappings with ours:

```lua
-- dump.lua: writes "mode<TAB>lhs<TAB>desc" for every global mapping to $OUT
local out = {}
for _, m in ipairs { 'n', 'x', 's', 'o', 'i', 'c', 't' } do
  for _, k in ipairs(vim.api.nvim_get_keymap(m)) do
    table.insert(out, m .. '\t' .. k.lhs .. '\t' .. (k.desc or k.rhs or ''))
  end
end
local f = io.open(vim.env.OUT, 'w'); f:write(table.concat(out, '\n')); f:close()
```

```bash
OUT=/tmp/def.tsv  nvim --clean --headless +'luafile dump.lua' +qa
OUT=/tmp/ours.tsv nvim --headless +'luafile dump.lua' +qa
diff <(sort /tmp/def.tsv) <(sort /tmp/ours.tsv) | grep '^<'   # defaults we changed or lost
```

Then read the new version's `:help news` for built-in, non-mapping keys too (like `]c`).

## Our customizations at a glance

- **Options:** Nerd Font icons, relative numbers, mouse off, hlsearch, native tabline
- **Keymaps:** arrow keys disabled (hjkl), `<leader>n` toggles relative numbers,
  `<leader>T…` tabs, smart-splits `<C-hjkl>` move and `<A-hjkl>` resize, `<leader>e` diagnostic float
- **Coding:** `<leader>sy/sY` symbols, `<leader>sC/sm/si` classes/methods/interfaces,
  `<leader>d…` diagnostics, `<leader>w…` workspace folders, `<leader>u…` inspection
- **Appearance:** follows the desktop light/dark mode (auto-dark-mode); Everforest by default
