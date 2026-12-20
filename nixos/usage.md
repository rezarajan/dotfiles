# NAME

dotfiles - install, switch or set up an environment from this repository

# SYNOPSIS

```
nix run github:rezarajan/dotfiles
nix run github:rezarajan/dotfiles -- --help
```

On the NixOS installer, which does not enable flakes, add `--extra-experimental-features 'nix-command flakes'` after `nix`.

# DESCRIPTION

A machine needs three things: an environment (a directory under `nixos/hosts/`, the same system everywhere), its own hardware file, and optionally a home-manager configuration. The hardware file is nixos-facter's report, kept on the machine itself in `/etc/nixos/facter.json` (next to `/etc/nixos/hostname`), never in the repo. From it come the CPU microcode, kernel modules and firmware, the GPU driver (NVIDIA included), VM guest tools, and the CachyOS kernel built for that CPU (zen4, x86-64-v4/v3/v2, or generic). No time zone is preconfigured: set it with `timedatectl set-timezone` or in Plasma's settings.

`dotfiles` is a menu over the upstream tools: it asks a few questions and prints every command before running it.

# ACTIONS

**Install this machine**, from its NixOS installer booted in UEFI mode (needs memory: the minimal installer and 8 GB). If the disk already holds an unfinished install, it offers to continue it: the disk is mounted (`mountScript` instead of `diskoScript`) and `nixos-install` reuses every package already on it.

```
sudo nixos-facter -o /tmp/facter.json
sudo $(env DOTFILES_DISK=<disk> nix build --impure <repo>#nixosConfigurations.<env>.config.system.build.diskoScript)
sudo install -D /tmp/facter.json /mnt/etc/nixos/facter.json; echo <name> | sudo tee /mnt/etc/nixos/hostname
sudo env DOTFILES_ROOT=/mnt nixos-install --impure --flake <repo>#<env>
sudo nixos-enter --root /mnt -c 'passwd <user>'
```

**Install another machine**, from anywhere with Nix, onto a machine booted from the installer in UEFI mode with a password set (`passwd`). It builds here, so the target needs little memory; an unfinished install is continued the same way (`--disko-mode mount`):

```
env DOTFILES_DISK=<disk> DOTFILES_ROOT=<files> nixos-anywhere --flake <repo>#<env> --target-host nixos@<address> \
  --option pure-eval false --generate-hardware-config nixos-facter <files>/etc/nixos/facter.json --extra-files <files> \
  --disk-encryption-keys /tmp/luks-passphrase /tmp/luks-passphrase --phases kexec,disko,install
ssh nixos@<address> sudo nixos-enter --root /mnt -c 'passwd <user>'; ssh nixos@<address> sudo reboot
```

**Switch environment**, on a NixOS. The first time, this adopts the machine: its hardware report and hostname are recorded, and a NixOS installed some other way keeps its own disks (its `hardware-configuration.nix`). Every earlier system stays in the boot menu, so trying an environment is safe:

```
sudo nixos-facter -o /etc/nixos/facter.json; hostname | sudo tee /etc/nixos/hostname    (first time only)
sudo nixos-rebuild switch --impure --flake <repo>#<env>
```

**Set up the home environment**, on a machine not running an environment:

```
home-manager switch --flake <repo>#<home>
```

# KEYS

Arrow keys move, Enter picks, Esc or Ctrl-C quits.

# ENVIRONMENT

| Variable | Answers |
|---|---|
| `DOTFILES_HOST` | the environment, a directory under `nixos/hosts/` |
| `DOTFILES_DISK` | the disk to install onto, e.g. `/dev/nvme0n1` |
| `DOTFILES_TARGET` | the machine to install over SSH, e.g. `nixos@192.168.1.20` |
| `DOTFILES_HOME` | the home configuration |

# FILES

`/etc/nixos/facter.json`, `/etc/nixos/hostname`: this machine. `/etc/nixos/hardware-configuration.nix`: its own disks, on a NixOS adopted without a reinstall.

# SEE ALSO

nixos-anywhere(1), nixos-install(8), nixos-rebuild(8), home-manager(1).
