# 🏠 Dotfiles

My whole machine as one Nix flake: the user environment (home-manager) and the
NixOS hosts that carry it. The same configuration also runs on a non-NixOS Linux
(this repo grew up on CachyOS), where Nix supplies the development environment
and the configs, and the distro supplies the rest.

<div align="center">

[![NixOS](https://img.shields.io/badge/NixOS-5277C3?style=flat&logo=nixos&logoColor=white)](nixos/)
[![Home Manager](https://img.shields.io/badge/Home_Manager-5277C3?style=flat&logo=nixos&logoColor=white)](home-manager/)
[![Neovim](https://img.shields.io/badge/Neovim-57A143?style=flat&logo=neovim&logoColor=white)](nvim/)
[![KDE Plasma](https://img.shields.io/badge/KDE_Plasma-1D99F3?style=flat&logo=kde&logoColor=white)](home-manager/desktop/)
[![Hyprland](https://img.shields.io/badge/Hyprland-00B4D8?style=flat&logo=wayland&logoColor=white)](hypr/)

</div>

---

## What you can build

| | Command | What it is |
| --- | --- | --- |
| NixOS environments | `nixos/hosts/<env>/` | One directory per environment; each becomes a `nixosConfigurations` entry, the same on every machine |
| install / switch / home | `nix run github:rezarajan/dotfiles` | A menu: install this or another machine, switch environment, or set up home |
| home: **cascadura** | `home-manager switch --flake .#cascadura` | The CachyOS install: everything it had, from Nix |
| home: **cascadura.laptop** | `home-manager switch --flake .#cascadura.laptop` | The same, tuned for battery: no Ghostty cursor animation |
| home: **dev** | `home-manager switch --flake .#dev` | The dev environment alone, on any Linux with Nix |

Every NixOS host shares:

- **btrfs on LUKS** (disko), with the CachyOS subvolume layout (`@ @home @root @srv @cache @log @tmp`) plus `@nix`
- **snapper** for `/` and `/home`, with **pre/post snapshots around every `nixos-rebuild switch`**, the NixOS equivalent of snap-pac
- **nftables everywhere**: the firewall, Tailscale (pinned with `TS_DEBUG_FIREWALL_MODE`), Docker (`firewall-backend`) and libvirt. Never iptables.
- **Tailscale**, Limine (one boot entry per generation), zram, Plasma 6 + Plasma Login Manager, and PipeWire

---

**Setting up another machine** (NixOS, another distro, or without Nix):
[docs/install.md](docs/install.md).

---

## Layout

```
flake.nix                 everything: homeConfigurations, nixosConfigurations (from nixos/hosts/), the dotfiles menu, checks
home-manager/             the user environment
  default.nix             entry; dotfiles.profiles.{dev,desktop,personal,gui}
  platform.nix            dotfiles.platform = generic | nixos (who owns /usr/bin vs the system profile)
  home.nix                identity, session variables, KDE theme choice
  profiles/               dev (portable CLI) · desktop (config + theming) · personal · gui (NixOS only)
  hosts/<name>.nix        one standalone configuration each, `--flake .#<name>`:
                          cascadura (CachyOS), cascadura.laptop (the same on battery)
  shell/                  fish (CachyOS fish config) + animated fastfetch greeting
  desktop/                KDE/GTK/Kvantum theming (generated, see CLAUDE.md), Hyprland, fonts, browser flags
  dotfiles/               zellij, yazi, zed
nixos/
  modules/                base · disk (disko) · snapper · boot · kernels · tuning · tailscale · desktop · dev · gaming · nvidia · vm
  hosts/{dev,personal,workstation}/
nvim/                     kickstart.nvim + our customizations → nvim/CUSTOMIZING.md
hypr/ waybar/ rofi/ swaync/ wlogout/ xdg-desktop-portal/   Hyprland session (hypr/readme.md)
quickshell/               the KDE session's top bar (replaces the Plasma panel)
ghostty/ starship/ freeze/ pipewire/ chromium-flags.conf electron-flags.conf
kde/                      snapshot of Plasma's mutable state (kde-backup-script.sh); restore by hand
```

### Profiles

`dotfiles.profiles` decides what the user environment contains:

| Profile | Contents | Where |
| --- | --- | --- |
| *(always)* | fish with the CachyOS config + greeting, zoxide, neovim and its config | everywhere |
| `dev` | CLI toolchain (jj, gh, node, uv, k8s tools, ...), starship, zellij, yazi | everywhere |
| `desktop` | KDE/GTK/Qt theming, Hyprland configs, fonts, ghostty/zed config, browser flags (config only, no packages) | everywhere |
| `personal` | personal CLI tools | everywhere |
| `gui` | graphical apps from nixpkgs (ghostty, zed, OBS, calibre, ...) | **NixOS only** |

GUI apps are NixOS-only on purpose. A nix-built GL app on another distro can't
find the host's GPU drivers without nixGL, so there the distro supplies them. This repo
used nixGL until 2026-12 (see #2).

Configs you edit often (nvim, ghostty, starship, hypr, waybar, ...) are linked
**out of the store**, straight into this checkout, so edits apply without a switch.
The checkout must therefore live at `~/git/dotfiles` (or set `dotfiles.repo`).

---

## On a non-NixOS distro (the CachyOS host)

Needs Nix with flakes. The distro provides the desktop session, the GUI apps and the
Qt plugin stack (`pacman -S kvantum kio plasma-integration breeze-gtk`; see CLAUDE.md
for why nix must never supply those here). The KDE session's bar also needs
`pacman -S quickshell cava ddcutil`.

```bash
git clone git@github.com:rezarajan/dotfiles.git ~/git/dotfiles
ln -sfn ~/git/dotfiles ~/.config/home-manager      # `home-manager switch` finds the flake
home-manager switch --flake ~/git/dotfiles#cascadura   # or #dev for the dev profile alone
```

Moving from the pre-2026-12 layout (flake in `home-manager/`, nvim and ghostty
linked by hand) takes one switch:

```bash
rm ~/.config/nvim ~/.config/ghostty                 # the hand-made links; home-manager owns them now
ln -sfn ~/git/dotfiles ~/.config/home-manager
home-manager switch --flake ~/git/dotfiles#cascadura
```

In a jj working copy, files you've just **added** are invisible to the flake until
they are in a commit (`jj commit`/`jj new`), because Nix reads git's index. Edits to tracked
files are seen right away.

---

## NixOS

### Install, switch, or set up home

One command, a menu that offers what makes sense where it runs:

```bash
nix run github:rezarajan/dotfiles
```

| Menu | Where | What it runs |
|---|---|---|
| Install this machine | its NixOS installer (`nmtui` for Wi-Fi; add `--extra-experimental-features 'nix-command flakes'` after `nix`) | nixos-facter, disko, nixos-install |
| Install another machine | anywhere with Nix | nixos-anywhere: builds here, installs over SSH onto a machine booted from the installer |
| Switch environment | a NixOS; the first time adopts it (keeps its disks), so any installed NixOS can try environments | nixos-rebuild switch |
| Set up the home environment | a machine not running an environment | home-manager switch |

Each action asks a few questions and prints every command before running it; the
commands themselves are in [nixos/usage.md](nixos/usage.md), which is also
`--help`.

**Environment + hardware file (+ home).** `nixos/hosts/<env>/` are environments: the
same system on every machine. An installed machine keeps one copy of the repo,
`/etc/nixos` (a clone, group-writable for `wheel`); its hardware report and chosen
environment sit in `nixos/machines/<hostname>/` there, staged but never committed. From
the report come the CPU microcode, kernel modules, GPU driver, VM guest tools, and the
CachyOS kernel built for that CPU. No time zone is preconfigured. Day to day:

```bash
git -C /etc/nixos pull
sudo nixos-rebuild switch
```

On a machine that is not NixOS, clone the repo to `~/git/dotfiles` yourself. Optional, once installed:
let the TPM unlock the disk (`sudo systemd-cryptenroll --tpm2-device=auto
/dev/disk/by-partlabel/disk-main-root`) and `sudo tailscale up`.

### Snapshots

```bash
snapper list                     # / : one pre/post pair per nixos-rebuild switch|test
snapper -c home list             # /home : hourly timeline
snapper status 41..42            # what a rebuild changed in /etc, /var/lib, ...
snapper undochange 41..42 FILE   # put one file back
```

To roll the **system** back, pick an older generation in the Limine menu (or
`nixos-rebuild switch --rollback`). Snapper covers the mutable state a generation
doesn't capture. Snapshots are not backups: they live on the same disk.

### What an environment sets

`nixos/modules/options.nix` (`dotfiles.host.*`): `profiles.dev`, `profiles.personal`
(gaming + responsiveness tuning), `hyprland` (the Hyprland session beside Plasma).
Hardware is never set: `nixos/modules/hardware.nix` reads it from the machine. Every
machine installed here shares one disk layout (`nixos/modules/disk.nix`); a NixOS
installed otherwise keeps its own disks.

The kernel is the plain NixOS option. `kernels.<source>` is that source's own
package set (`nixos/modules/kernels.nix`); `kernels.cachyos.<kernel>` picks the build
of that kernel made for the machine's CPU (zen4, x86-64-v4/v3/v2, or generic):

```nix
boot.kernelPackages = kernels.cachyos.linuxPackages-cachyos-latest;  # nix-cachyos-kernel
boot.kernelPackages = kernels.nixos.linux_zen;                       # pkgs.linuxKernel.packages
```

Unset, an environment runs nixpkgs' default kernel.

---

## Neovim

kickstart.nvim plus our customizations, on Neovim's built-in `vim.pack`. Pull upstream
changes with `scripts/sync-kickstart.sh`. See [nvim/CUSTOMIZING.md](nvim/CUSTOMIZING.md).

## Theming

One design system (Gruvbox Dragon / Everforest / Rosé Pine, acrylic, light + dark)
generated from `home-manager/desktop/kvantum/tools/palettes/` onto KDE, GTK, Qt and the
Hyprland stack. `CLAUDE.md` explains the rules and the pitfalls; `hypr/readme.md` covers
the Hyprland session.

### The bar (KDE session)

`quickshell/` replaces the Plasma top panel: desktops, window title and global menu,
tray, memory, and a control centre. In the middle, one island hangs from the top edge with the track, clock and
transport; a click grows it into Media and Calendar tabs (`popups/Hub.qml`). It also serves desktop
notifications. `home-manager/desktop/quickshell.nix` runs it as `acrylic-bar.service`;
`dotfiles.kde.bar = "plasma"` keeps the KDE panel instead.

Panels are keyboard reachable through
`qs -c acrylic ipc call panel toggle media|calendar|control|volume|network|bluetooth|display|power|notifications|menu`.

#### Removing the KDE panel

Home Manager does not remove an existing panel. Back up its configuration first:

```sh
mkdir -p ~/.local/share/kde-panel-backup
cp -n ~/.config/{plasma-org.kde.plasma.desktop-appletsrc,plasmashellrc} ~/.local/share/kde-panel-backup/
```

`cp -n` keeps an earlier backup; delete that folder to take a fresh one. Then
right-click the panel, *Show Panel Configuration*, *Delete Panel*. Until then the
Plasma panel keeps serving notifications.

#### Restoring it

```sh
systemctl --user stop acrylic-bar plasma-plasmashell
cp ~/.local/share/kde-panel-backup/{plasma-org.kde.plasma.desktop-appletsrc,plasmashellrc} ~/.config/
systemctl --user start plasma-plasmashell
```

This also reverts wallpaper and desktop widget changes made since the backup. To
keep the panel, set `dotfiles.kde.bar = "plasma"` and `home-manager switch`;
otherwise the Quickshell bar starts again at the next login.

---

## License

See [LICENSE](LICENSE).
