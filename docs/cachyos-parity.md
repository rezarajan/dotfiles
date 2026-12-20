# CachyOS → NixOS parity (workstation)

How the `workstation` host reproduces the CachyOS install it replaces, and every
place where the two intentionally differ. Re-check after changing either side:

```bash
scripts/cachyos-parity.sh            # on the CachyOS install; builds the host first
```

The script matches every explicitly installed pacman package (`pacman -Qqe`)
against the built host. A package counts as provided when one of its binaries or
`.desktop` files is in the system profile or the home-manager profile.

**Last run (2026-12-20):** 144 of 190 packages with binaries are provided. The other
46 are listed below. The 96 packages without binaries (libraries, firmware, fonts,
themes, meta-packages) were checked by hand: kernels, NVIDIA (`nvidia.nix`),
firmware, fonts (`desktop.nix`), gstreamer/VLC/phonon, thumbnailers, gvfs, nss-mdns,
NetworkManager-openvpn, kwallet-pam (Plasma), Kurve and the smart video wallpaper
(`nixos/pkgs/`), and v4l2loopback.

## Same thing, NixOS mechanism

| On CachyOS | On NixOS |
| --- | --- |
| pacman, paru, pacman-contrib, pkgfile, reflector, rebuild-detector, shelly, cachy-update, cachyos-rate-mirrors, cachyos-packageinstaller | the flake; `nixos-rebuild switch`; `nix flake update` |
| linux-cachyos(-lts) + cachyos-kernel-manager, chwd, hwdetect | `boot.kernelPackages` (CachyOS zen4 kernel, nix-cachyos-kernel); `hardware.nvidia`; the generation menu is the fallback kernel |
| mkinitcpio, cachyos-hooks, limine-mkinitcpio-hook, os-prober | NixOS builds the initrd and the Limine entries; Windows is an explicit `extraEntries` |
| snapper + snap-pac + limine-snapper-sync | snapper + the pre/post hooks around `nixos-rebuild` (`snapper.nix`); system rollback through generations |
| ufw, iptables, plasma-firewall | `networking.firewall` on nftables (declarative; no KCM) |
| scx-manager, scx-scheds | `services.scx-loader` (scx_lavd) |
| ananicy-cpp + cachyos-settings sysctls | `services.ananicy` + CachyOS rules; `boot.kernel.sysctl` in `cachyos.nix` |
| cachyos-hello, cachyos KDE themes/wallpapers, cachyos-fish-config | not needed: our own themes (home-manager), and the CachyOS fish config pinned from upstream |
| netctl, iwd | NetworkManager (iwd was installed but not running) |
| lsb-release | `/etc/os-release` |

## Present, not on PATH

gamescope (a `/run/wrappers` binary with cap_sys_nice), fusermount (wrapper), the CUPS
filters, gutenprint and foomatic (the CUPS service's drivers), dnsmasq (inside libvirt),
xl2tpd (NetworkManager-l2tp), usb_modeswitch (udev rules), logrotate (service),
nvidia-container-toolkit (CDI for Docker), qemu-user-static (`boot.binfmt` aarch64).

## Not used on this machine

hyprlock, swaylock and xdg-desktop-portal-hyprland: there is no Hyprland session on
the CachyOS install; `dotfiles.host.hyprland.enable` adds them. mdadm and dmraid:
there is no RAID.

## Not available from nixpkgs

| Package | Why | Instead |
| --- | --- | --- |
| dcraw | marked insecure (CVE-2018-19655 and others) | libraw (KDE's RAW support) |
| age-plugin-tpm | marked broken (2026-12) | re-add when fixed (commented in `base.nix`) |
| fuseiso | not packaged | `udisksctl loop-setup` / Dolphin mounts ISOs |
| s-nail | not packaged | none needed |

## Flatpaks

StreamController, RustDesk, Slack, AppFlowy, Blender, GNOME Chess, KRDC and
LibreOffice come from nixpkgs instead (`home-manager/profiles/gui.nix`).
Flatpak is still enabled for anything else.
