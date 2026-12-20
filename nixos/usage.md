# NAME

dotfiles - install, switch or set up an environment from this repository

# SYNOPSIS

```
nix run github:rezarajan/dotfiles
nix run github:rezarajan/dotfiles -- --help
```

On the NixOS installer, which does not enable flakes, add `--extra-experimental-features 'nix-command flakes'` after `nix`.

# DESCRIPTION

A machine needs three things: an environment (a directory under `nixos/hosts/`, the same system everywhere), its own hardware file, and optionally a home-manager configuration. The hardware file is nixos-facter's report; from it come the CPU microcode, kernel modules and firmware, the GPU driver (NVIDIA included), VM guest tools, and the CachyOS kernel built for that CPU (zen4, x86-64-v4/v3/v2, or generic). No time zone is preconfigured: set it with `timedatectl set-timezone` or in Plasma's settings.

An installed machine keeps **one** copy of the repo: `/etc/nixos`, a git clone owned by root and group-writable for `wheel` (home-manager's live configs link into it too). The machine's own files live in `nixos/machines/<hostname>/` there: `facter.json`, `environment` (one word: the environment it runs) and, when needed, `default.nix` (its install disk, or its own disks if it was adopted). They are staged in git and never committed (`.gitignore`), so the flake builds `nixosConfigurations.<hostname>` purely. Day to day:

```
git -C /etc/nixos pull
sudo nixos-rebuild switch
```

To change environment, write another name into `nixos/machines/<hostname>/environment`, then `sudo nixos-rebuild switch`. Because the machine's files are staged, not committed, never run `git reset --hard` or `git stash` in `/etc/nixos`.

`dotfiles` is a menu over the upstream tools for the steps before that: it asks a few questions and prints every command before running it.

# ACTIONS

**Install this machine**, from its NixOS installer booted in UEFI mode (needs memory: the minimal installer and 8 GB). Everything an install needs is checked first: firmware, memory, the environment and its size, the disk. If the disk holds an unfinished install, it offers to continue it, reusing every package already on it.

```
git clone <repo> <clone>; echo <env> > <clone>/nixos/machines/<name>/environment
echo '{ disko.devices.disk.main.device = "<disk>"; }' > <clone>/nixos/machines/<name>/default.nix
sudo nixos-facter -o <clone>/nixos/machines/<name>/facter.json; git -C <clone> add -f nixos/machines/<name>
sudo $(nix build <clone>#nixosConfigurations.<name>.config.system.build.diskoScript)     (mountScript to continue)
sudo cp -a <clone> /mnt/etc/nixos      (root-owned, group-writable for wheel)
sudo nixos-install --flake /mnt/etc/nixos#<name>
sudo nixos-enter --root /mnt -c 'passwd <user>'
```

**Install another machine**, from anywhere with Nix, onto a machine booted from the installer in UEFI mode with a password set (`passwd`). The same checks run first; it builds here, so the target needs little memory:

```
git clone <repo> <clone>; (the machine directory, as above)
nixos-anywhere --flake path:<clone>#<name> --target-host nixos@<address> \
  --generate-hardware-config nixos-facter <clone>/nixos/machines/<name>/facter.json \
  --disk-encryption-keys /tmp/luks-passphrase /tmp/luks-passphrase --phases kexec,disko,install
(the clone is copied to the target's /etc/nixos); ssh nixos@<address> sudo nixos-enter --root /mnt -c 'passwd <user>'
```

**Switch environment**, on a NixOS. The first time, on a NixOS installed some other way, it adopts it: its old `/etc/nixos` is kept as `/etc/nixos.before-dotfiles`, the repo is cloned in its place, and the machine keeps its own disks (its `hardware-configuration.nix`). Every earlier system stays in the boot menu, so trying an environment is safe:

```
echo <env> > /etc/nixos/nixos/machines/<hostname>/environment
sudo nixos-rebuild switch
```

**Set up the home environment**, on a machine that is not NixOS:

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

`/etc/nixos`: the repo, this machine's one copy. `/etc/nixos/nixos/machines/<hostname>/`: this machine's files, staged, never committed.

# SEE ALSO

nixos-anywhere(1), nixos-install(8), nixos-rebuild(8), home-manager(1).
