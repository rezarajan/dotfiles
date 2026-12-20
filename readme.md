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
| NixOS hosts | `nixos/hosts/<host>/` | One directory per host; each becomes a `nixosConfigurations` entry |
| install / switch | `nix run github:rezarajan/dotfiles` | Install a host from the NixOS installer, or switch an installed system to another host |
| VMs | `nix run .#vm-<host>` | Any host in a throwaway QEMU VM, on its real btrfs/snapper disk layout |
| home: **cascadura** | `home-manager switch --flake .#cascadura` | The CachyOS install: everything it had, from Nix |
| home: **dev** | `home-manager switch --flake .#dev` | The dev environment alone, on any Linux with Nix |

Every NixOS host shares:

- **btrfs on LUKS** (disko), with the CachyOS subvolume layout (`@ @home @root @srv @cache @log @tmp`) plus `@nix`
- **snapper** for `/` and `/home`, with **pre/post snapshots around every `nixos-rebuild switch`**, the NixOS equivalent of snap-pac
- **nftables everywhere**: the firewall, Tailscale (pinned with `TS_DEBUG_FIREWALL_MODE`), Docker (`firewall-backend`) and libvirt. Never iptables.
- **Tailscale**, Limine (one boot entry per generation), zram, Plasma 6 + Plasma Login Manager, and PipeWire

---

## Layout

```
flake.nix                 everything: homeConfigurations, nixosConfigurations (from nixos/hosts/), the install/switch app, vm-<host> apps, checks
home-manager/             the user environment
  default.nix             entry; dotfiles.profiles.{dev,desktop,personal,gui}
  platform.nix            dotfiles.platform = generic | nixos (who owns /usr/bin vs the system profile)
  home.nix                identity, session variables, KDE theme choice
  profiles/               dev (portable CLI) · desktop (config + theming) · personal · gui (NixOS only)
  hosts/cascadura.nix     the standalone CachyOS host
  shell/                  fish (CachyOS fish config) + animated fastfetch greeting
  desktop/                KDE/GTK/Kvantum theming (generated, see CLAUDE.md), Hyprland, fonts, browser flags
  dotfiles/               zellij, yazi, zed
nixos/
  modules/                base · disk (disko) · snapper · boot · kernels · tuning · tailscale · desktop · dev · gaming · nvidia · vm
  hosts/{dev,personal,workstation}/
nvim/                     kickstart.nvim + our customizations → nvim/CUSTOMIZING.md
hypr/ waybar/ rofi/ swaync/ wlogout/ xdg-desktop-portal/   Hyprland session (hypr/readme.md)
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
for why nix must never supply those here).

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

### Install, or switch hosts

One command for both. It asks which host (one per directory in `nixos/hosts/`):

```bash
nix --extra-experimental-features 'nix-command flakes' run github:rezarajan/dotfiles
```

- **From the NixOS installer** (connect to the network first, e.g. `nmtui`): it then
  asks for the disk (**erased**), the disk-encryption passphrase and your password,
  and installs. Reboot when it says so. Other operating systems on other disks stay
  reachable from the firmware's boot menu.
- **On an installed system**: it switches to the chosen host
  (`nixos-rebuild switch`) and nothing else. Every host shares one disk layout, so
  switching never touches the disk.

Before anything is erased, every answer is shown on one screen to review or change.
Quitting keeps the host and disk choices (never secrets) until reboot, to resume.
Every question can also be answered up front with `DOTFILES_*` variables, so the
whole install or switch fits on one line:

```bash
DOTFILES_HOST=personal nix run github:rezarajan/dotfiles   # switch, no questions
```

The full usage, including every variable, is [nixos/usage.md](nixos/usage.md). It is
also the command's own help (`nix run github:rezarajan/dotfiles -- --help`) and, on
every installed host, `man dotfiles`.

On first login the repo is cloned to `~/git/dotfiles`. From there,
`nix run ~/git/dotfiles` does the same from your local checkout.

Optional, once installed: let the TPM unlock the disk instead of typing the passphrase
(`sudo systemd-cryptenroll --tpm2-device=auto /dev/disk/by-partlabel/disk-main-root`), and
`sudo tailscale up`.

### Try a host in a VM

```bash
nix run ~/git/dotfiles#vm-<host>     # login: cascadura / nixos (VM only)
```

The VM boots from a disk image formatted exactly like a real install: btrfs
subvolumes, snapper and the rebuild hooks all work in it. Only the VM differs: no
disk encryption, a known password, passwordless sudo, and no GPU for NVIDIA.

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

### The hosts' knobs

`nixos/modules/options.nix` (`dotfiles.host.*`): `profiles.dev`, `profiles.personal`
(gaming + responsiveness tuning), `nvidia`, `hyprland` (adds the Hyprland session
beside Plasma), `vm`. Every host shares one disk layout (`nixos/modules/disk.nix`).

The kernel is the plain NixOS option. `kernels.<source>` is that source's own
package set (`nixos/modules/kernels.nix`), so any attribute it provides works:

```nix
boot.kernelPackages = kernels.cachyos.linuxPackages-cachyos-latest-zen4;  # nix-cachyos-kernel
boot.kernelPackages = kernels.nixos.linux_zen;                            # pkgs.linuxKernel.packages
```

Unset, a host runs nixpkgs' default kernel.

---

## Neovim

kickstart.nvim plus our customizations, on Neovim's built-in `vim.pack`. Pull upstream
changes with `scripts/sync-kickstart.sh`. See [nvim/CUSTOMIZING.md](nvim/CUSTOMIZING.md).

## Theming

One design system (Gruvbox Dragon / Everforest / Rosé Pine, acrylic, light + dark)
generated from `home-manager/desktop/kvantum/tools/palettes/` onto KDE, GTK, Qt and the
Hyprland stack. `CLAUDE.md` explains the rules and the pitfalls; `hypr/readme.md` covers
the Hyprland session.

---

## License

See [LICENSE](LICENSE).
