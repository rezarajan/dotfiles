# Hyprland — Gruvbox Dragon

Lua configuration for Hyprland ≥ 0.55 (the release that replaced hyprlang
with the typed `hl` Lua API). Designed to feel like the KDE session this
repo also ships: same palette, fonts, radii, animation speed and keybinding
muscle memory, generated from the same single source of truth.

## Layout

```
hypr/
├── hyprland.lua        entry point — requires the modules below, in order
├── lua/
│   ├── palette.lua     GENERATED color tokens (do not edit — see below)
│   ├── theme.lua       design tokens + active dark/light variant
│   ├── apps.lua        default applications, script paths
│   ├── env.lua         environment variables
│   ├── monitors.lua    monitor defaults + the saved layout, if any
│   │                     (monitors-local.lua, gitignored)
│   ├── options.lua     general / decoration / input / layouts
│   ├── animations.lua  curves + animation tree
│   ├── rules.lua       window / layer / workspace rules
│   ├── binds.lua       keybindings
│   ├── autostart.lua   session services (hl.on "hyprland.start")
│   └── local.lua.example  per-machine overrides → copy to local.lua (gitignored)
├── theme/              GENERATED hyprlock color tokens (dark/light)
├── scripts/            theme-mode, menu, screenshot, record, audio, …
├── hypridle.conf · hyprlock.conf · hyprpaper.conf
└── readme.md
```

Each module runs in its own scope (Hyprland's patched `require`), so a
runtime error in one file leaves the rest of the session working. The
config hot-reloads on save; `hyprctl configerrors` shows problems.

## Theming — one source of truth

Colors are **generated**, never hand-written. Palettes are swappable
modules in `home-manager/desktop/kvantum/tools/palettes/`; switching the
whole desktop to a new one is three steps:

1. copy `palettes/gruvbox_dragon.py` to `palettes/<name>.py` and edit the
   hex tables (dark + light variants, accents, opacities)
2. set `ACTIVE_PALETTE = "<name>"` in `tools/palette.py`
3. run `tools/generate_all.py`, then `theme-mode.sh apply` (Hyprland) or
   `home-manager switch` / `nixos-rebuild switch` (KDE machines)

`generate_all.py` re-emits every palette-derived artifact, including:

- `hypr/lua/palette.lua` (borders, groupbar, misc colors)
- `waybar/colors-{dark,light}.css`, `rofi/colors-{dark,light}.rasi`,
  `swaync/colors-{dark,light}.css`, `wlogout/colors-{dark,light}.css`
- `hypr/theme/hyprlock-{dark,light}.conf`

`scripts/theme-mode.sh toggle|set|apply` switches dark/light: it writes
`~/.local/state/gruvbox/mode`, copies the matching token files over the
gitignored `colors.*` active copies, broadcasts the portal color-scheme via
gsettings (GTK apps + ghostty follow instantly), switches the Kvantum theme
(Qt apps) and cursor, then reloads Hyprland, waybar and swaync in place.
Bound to **Super+Shift+W**.

## Daily driving

- **Super+/** — searchable keybinding cheatsheet (live from `hyprctl binds`).
- **Video calls**: screen sharing runs through xdg-desktop-portal-hyprland
  (window/output picker). **Super+A / Super+Shift+A** switch speaker /
  microphone mid-call (streams migrate immediately). A privacy chip
  appears in the bar whenever an app holds the microphone or camera
  (tooltip names the apps; click opens the mixer on the live streams).
- **Bar applets**: the volume and bluetooth icons drop their settings
  panel down from the bar (dismissed on focus loss or click-outside, like
  plasma popups); the network icon opens a plasma-nm-style rofi menu
  (Wi-Fi list with signal strength, one-click connect with password
  prompt, Wi-Fi toggle, VPN activation — right-click for the connection
  editor). A watcher raises a KDE-style "Sign-in required" notification
  with an "Open sign-in page" button on captive-portal networks. The
  sun/moon button toggles light/dark.
- **Displays**: **Super+D** opens the displays applet — Extend / Mirror /
  Solo presets, a per-output on/off switch, and a click-to-cycle refresh
  rate (handy because EDID-preferred is routinely the 60 Hz mode on a
  high-refresh panel). A chip appears in the bar whenever more than one
  output is attached, showing how many are lit. **Super+Shift+D** (or
  *Arrange…*) opens `wdisplays` for full drag-and-drop placement.
  *Save layout* writes `lua/monitors-local.lua`, which the config reloads
  on every start.

  Note `nwg-displays` cannot be used here: it applies changes with
  `hyprctl keyword monitor`, and the Lua parser rejects that outright
  ("keyword can't work with non-legacy parsers"). Everything in
  `scripts/monitors.sh` goes through `hyprctl eval 'hl.monitor{…}'`
  instead, and `wdisplays` drives the compositor over
  `zwlr_output_manager_v1`, which is unaffected.
- **Credentials / keyring**: browsers derive their cookie and password
  encryption key from the desktop they detect. `XDG_CURRENT_DESKTOP=Hyprland`
  is not a desktop Chromium recognises, so it used to fall back to its
  `basic` store — a hardcoded key — and silently discard everything the
  KDE session had encrypted through KWallet, profile by profile. Two
  pieces fix it, and both are needed for the two sessions to behave
  identically:
  `xdg-desktop-portal/hyprland-portals.conf` names `kwallet` for
  `org.freedesktop.impl.portal.Secret` (no hyprland or gtk backend
  implements Secret at all, and `kwallet.portal` ships `UseIn=kde`), and
  `chromium-flags.conf` pins `--password-store=kwallet6`. Verify with
  `jq .os_crypt "~/.config/chromium/Local State"` — `portal.prev_init_success`
  must be `true`; a freshly written cookie should carry a `v11` tag, not `v10`.
- **Super+Shift+R** toggles screen recording (wf-recorder); the bar shows a
  red ● REC chip while active.
- **Super+V** clipboard history, **Super+Shift+S** region screenshot.

## Packages (Arch names)

```
hyprland waybar swaync rofi-wayland swww swaybg hypridle hyprlock swaylock
hyprpolkitagent xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
pipewire wireplumber pipewire-pulse pavucontrol
grim slurp swappy wf-recorder cliphist wl-clipboard libnotify
brightnessctl playerctl jq psmisc imagemagick python-gobject wdisplays
networkmanager nm-connection-editor network-manager-applet blueman
inter-font ttf-jetbrains-mono ttf-nerd-fonts-symbols
qt6-wayland plasma-integration qt6ct kvantum breeze breeze-gtk breeze-icons polkit
```

Application theming without KDE: `scripts/install-theme-assets.sh` links
the repo's cursors, GTK theme pair, Kvantum themes and KDE color schemes
into `~/.local/share` / `~/.config/Kvantum` (add `--icons` to fetch the
Gruvbox-Plus icon pack); `theme-mode.sh` then maintains the pieces KDE
used to own — the GTK `colors.css` named-color sheet, `qt6ct.conf`
(Kvantum style + icons) and the `kdeglobals` color scheme (edited via
`kwriteconfig6 --notify` when the file is KDE-managed, installed from a
generated template otherwise). GTK apps, Chromium, ghostty, and Qt/KDE
apps like Dolphin all follow the same palette and the light/dark toggle.

`python-gobject` must be the one carrying the GTK 3 typelibs — the GTK
applets (media, calendar, displays) need `gi.require_version("Gtk",
"3.0")` to resolve, which PyGObject alone does not provide. A nix
`python3.withPackages [pygobject3]` env satisfies the import but not the
typelib and shadows the distro interpreter in `PATH`, so `scripts/panel.sh`
probes for a python that actually reaches GTK rather than trusting
`python3` (override with `GRUVBOX_PYTHON`).

The audio applet prefers `pwvucontrol` when present (AUR on Arch,
`pwvucontrol` in nixpkgs) and falls back to `pavucontrol`.
The session menu (lock/logout/power) is rofi-based (`scripts/power-menu.sh`,
Super+Backspace or the bar's ⏻ button); the `wlogout/` config remains for
those who prefer it (AUR: `yay -S wlogout`). Tested end-to-end on
Hyprland 0.56.2 in a VirtualBox VM (waybar, rofi, swaync, theming toggle,
screenshots, recording, portals); hyprpaper/hyprlock need a real GPU — in
VMs the session falls back to swaybg automatically, and swaylock can stand
in for hyprlock.

## Install

### On NixOS

Set `dotfiles.host.hyprland.enable = true;` on the host
(`nixos/hosts/<name>`). That enables `programs.hyprland` and hyprlock (with
their PAM service) system-wide, and the home-manager Hyprland module with all
of its companion packages from nixpkgs.

### With home-manager on another distro

In `home-manager/hosts/<host>.nix`:

```nix
dotfiles.hyprland.enable = true;    # config symlinks
dotfiles.hyprland.packages = true;  # the CLI companions from nixpkgs
```

Hyprland and every GUI/GL companion (waybar, swaync, rofi, hyprpaper, ...)
come from the distro there: nix-built GL programs can't find a non-NixOS
host's GPU drivers, and this repo no longer uses nixGL to paper over that.
hyprlock/swaylock must be the distro's in any case (PAM, see CLAUDE.md).

### Manual install (no Nix)

1. Install the packages from the list above (Arch names; `wlogout` and
   `pwvucontrol` are AUR and optional).
2. Clone this repo to `~/git/dotfiles` and symlink the configs:

   ```sh
   for d in hypr waybar rofi swaync wlogout; do
     ln -sfn ~/git/dotfiles/$d ~/.config/$d
   done
   mkdir -p ~/.config/xdg-desktop-portal
   ln -sf ~/git/dotfiles/xdg-desktop-portal/hyprland-portals.conf \
     ~/.config/xdg-desktop-portal/hyprland-portals.conf
   ```

3. Link the theme assets (cursors, GTK/Kvantum themes, KDE color
   schemes, Dolphin integration) and fetch the icon pack:

   ```sh
   bash ~/git/dotfiles/hypr/scripts/install-theme-assets.sh --icons
   ```

4. Log into Hyprland (via a display manager, `start-hyprland` from a
   tty, or an autologin getty). `session-start.sh` runs everything else:
   theme application, bar, notifications, wallpaper, idle, watchers.
5. Per-machine monitors/env: copy `hypr/lua/local.lua.example` to
   `hypr/lua/local.lua` and edit (gitignored).
