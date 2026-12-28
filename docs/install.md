# Setting up another machine

Three routes, best first. All of them give the same Plasma desktop: the
Quickshell bar, the theme (Everforest, light and dark), fonts, and the app
configs.

| Machine | Route | You do by hand |
| --- | --- | --- |
| NixOS, or a machine to install NixOS on | [1. NixOS](#1-nixos) | remove the default panel |
| Another Linux, Nix allowed | [2. Home Manager](#2-another-distro-with-home-manager) | install the distro packages |
| Another Linux, no Nix | [3. By hand](#3-by-hand-without-nix) | everything, and repeat after updates |

## 1. NixOS

Install or adopt the machine with the menu (details in
[nixos/usage.md](../nixos/usage.md)):

```bash
nix --extra-experimental-features 'nix-command flakes' run github:rezarajan/dotfiles
```

An existing install updates with:

```bash
git -C /etc/nixos pull
sudo nixos-rebuild switch
```

`flake.lock` pins every version, so two machines on the same commit build the
same packages. The environment brings Plasma, the bar and what it needs,
`ddcutil` with i2c access, power profiles and the Better Blur DX effect.

After the first login:

1. Remove Plasma's default panel: right-click it, *Show Panel Configuration*,
   *Delete Panel*. The bar is also the notification server, and the panel holds
   that role until it is gone. Log out and in.
2. If the theme or blur has not applied, run `sudo nixos-rebuild switch` once
   more from inside the session.
3. Log out and in once so the `i2c` group takes effect (brightness slider).

Not available on NixOS from this repo: Strata (`Meta+E`) and Thorium, which
nixpkgs does not package.

## 2. Another distro, with Home Manager

The distro supplies Plasma 6, the GUI apps and everything that loads Qt
plugins. Nix supplies the configs, themes, icons, cursors and command-line
tools.

### Distro packages

Arch and CachyOS:

```bash
sudo pacman -S --needed quickshell cava ddcutil kvantum kio plasma-integration \
  breeze-gtk python-dbus python-gobject power-profiles-daemon ghostty chromium
```

Other distros need the equivalents, with Plasma 6 and Quickshell 0.3 or newer.
Only CachyOS has been tested. The modules expect these under `/usr/bin` and
`/usr/lib/qt6`, so a distro that uses other paths or names (Fedora has
`/usr/lib64` and `qdbus-qt6`) loses the forced blur and some theme switching
until they are linked.

The configuration leaves a few more tools to the distro, which CachyOS already
has. Elsewhere, install `cachyos-fish-config` (or see below), `zellij`,
`yt-dlp` and `ani-cli`.

Arch's `ddcutil` package sets up the i2c access that monitor brightness needs.
Log out and in after installing it. If `ddcutil detect` still finds nothing,
load the `i2c-dev` module and see `ddcutil environment`.

### Nix and the configuration

Install Nix with flakes enabled ([installer](https://determinate.systems/nix-installer/)), then:

```bash
git clone https://github.com/rezarajan/dotfiles.git ~/git/dotfiles
ln -sfn ~/git/dotfiles ~/.config/home-manager
nix run home-manager -- switch --flake ~/git/dotfiles#cascadura -b backup
```

The checkout has to be at `~/git/dotfiles`: many configs link into it.

**Another user name, or not CachyOS.** Add `home-manager/hosts/<name>.nix`:

```nix
{
  imports = [ ./cascadura.nix ];
  home.username = "alice";          # drop if it is cascadura
  dotfiles.fishFromDistro = false;  # not CachyOS: fish setup from nixpkgs
}
```

add `<name> = mkHome [ ./home-manager/hosts/<name>.nix ];` beside `cascadura`
in `flake.nix`, commit, and switch to `#<name>`.

### After the first switch

- Remove the Plasma panel ([readme](../readme.md#removing-the-kde-panel)), then log out and in.
- For blur behind Chromium and Obsidian (Arch only):
  `cd ~/git/dotfiles/kde/better-blur-dx && makepkg -sif`, then switch again.
  Rebuild it after every KWin update.
- Rebuild `quickshell` if it warns it was built against an older Qt.

To update: `git -C ~/git/dotfiles pull && home-manager switch --flake ~/git/dotfiles#cascadura`.

## 3. By hand, without Nix

This copies the committed theme files and links the bar. It is not identical:
there are no recoloured folder icons (stock Papirus instead), no Plasma
shortcuts or KWin settings, and no fish setup.

Install the packages from route 2, plus Inter, JetBrains Mono, the Nerd Font
symbols and Papirus (Arch: `inter-font ttf-jetbrains-mono
ttf-nerd-fonts-symbols papirus-icon-theme`). Then clone and, **in bash**, run:

```bash
git clone https://github.com/rezarajan/dotfiles.git ~/git/dotfiles
D=~/git/dotfiles/home-manager/desktop
C=~/.config
S=~/.local/share
mkdir -p $C/{Kvantum,quickshell,gtk-3.0,gtk-4.0,systemd/user} \
  $S/{color-schemes,icons,themes,applications,plasma/look-and-feel,plasma/desktoptheme}

# theme
cp $D/color-schemes/*.colors $S/color-schemes/
cp -r $D/look-and-feel/. $S/plasma/look-and-feel/
cp -r $D/plasma-theme/. $S/plasma/desktoptheme/
cp -a $D/cursors/. $S/icons/
cp -r $D/gtk/themes/. $S/themes/
cp -r $D/kvantum/{Everforest,EverforestDark,Gruvbox,GruvboxDark,RosePine,RosePineDark} $C/Kvantum/
printf '[General]\ntheme=Everforest\n' > $C/Kvantum/kvantum.kvconfig

# GTK: the Breeze base the themes import, and the acrylic rules
mkdir -p $S/themes/.breeze-base
cp -rL /usr/share/themes/{Breeze,Breeze-Dark} $S/themes/.breeze-base/
cp $D/gtk/gruvbox-acrylic-gtk3.css $C/gtk-3.0/gruvbox-acrylic.css
cp $D/gtk/gruvbox-acrylic-gtk4.css $C/gtk-4.0/gruvbox-acrylic.css
mkdir -p $C/gtk-4.0/gruvbox-palettes
cp $D/gtk/palettes/*.css $C/gtk-4.0/gruvbox-palettes/
ln -sfn gruvbox-palettes/Everforest.css $C/gtk-4.0/gruvbox-palette.css
for v in 3.0 4.0; do
  grep -qs gruvbox-acrylic $C/gtk-$v/gtk.css || echo "@import 'gruvbox-acrylic.css';" >> $C/gtk-$v/gtk.css
done

# the bar
ln -sfn ~/git/dotfiles/quickshell $C/quickshell/acrylic
cat > $S/applications/org.quickshell.desktop <<'END'
[Desktop Entry]
Type=Application
Name=Quickshell
NoDisplay=true
Exec=/usr/bin/quickshell
X-KDE-Wayland-Interfaces=org_kde_plasma_window_management
END
cat > $C/systemd/user/acrylic-bar.service <<'END'
[Unit]
Description=Quickshell bar
PartOf=graphical-session.target
After=graphical-session.target
ConditionEnvironment=XDG_CURRENT_DESKTOP=KDE

[Service]
ExecStart=/usr/bin/quickshell -c acrylic
Environment=QT_QPA_PLATFORMTHEME=kde
Restart=on-failure
RestartSec=2

[Install]
WantedBy=graphical-session.target
END

# app configs
ln -sfn ~/git/dotfiles/ghostty $C/ghostty
ln -sfn ~/git/dotfiles/nvim $C/nvim
ln -sfn ~/git/dotfiles/chromium-flags.conf $C/chromium-flags.conf
```

`ln -sfn` puts the link *inside* a folder that already exists, so move your own
`ghostty` or `nvim` config away first.

Then, inside a Plasma session:

```bash
kbuildsycoca6
kwriteconfig6 --file kdeglobals --group KDE --key DefaultLightLookAndFeel everforest-light
kwriteconfig6 --file kdeglobals --group KDE --key DefaultDarkLookAndFeel everforest
plasma-apply-lookandfeel -a everforest
systemctl --user daemon-reload
systemctl --user enable acrylic-bar
```

In System Settings set the icon theme to Papirus-Dark and the fonts to Inter
10.5 and JetBrains Mono 10. Remove the Plasma panel
([readme](../readme.md#removing-the-kde-panel)), then log out and in.
Keybindings, if wanted, are listed in
[home-manager/desktop/plasma.nix](../home-manager/desktop/plasma.nix).

To update: `git pull`. The bar and app configs are live; run the theme copies
again if the theme changed.

## What no route carries over

Wallpaper and desktop widgets, monitor arrangement and scale, app logins,
browser extensions, and KWallet. `kde/` holds a snapshot of some Plasma state
to restore by hand.
