# NAME

dotfiles - install a NixOS host from this repository, or switch to another one

# SYNOPSIS

```
nix --extra-experimental-features 'nix-command flakes' run github:rezarajan/dotfiles
nix run github:rezarajan/dotfiles -- --help | --man
```

The `--extra-experimental-features` part is only needed on the NixOS installer, which does not enable flakes. On an installed system `man dotfiles` shows this page.

# DESCRIPTION

One command, two journeys, picked by where it runs:

**From the NixOS installer**, it installs. Connect to the network first (`nmtui` for Wi-Fi). It asks for the host, the disk (**everything on it is erased**), the disk-encryption passphrase and your password, shows every answer on one review screen, and installs once you confirm. Reboot when it says so.

**On an installed NixOS**, it switches to another host (`nixos-rebuild switch`). It never touches the disk: every host shares one disk layout. Before switching it checks that this machine's disks are mounted exactly as the host expects, and refuses otherwise, for example on a machine installed some other way, which would not boot.

The hosts are the directories under `nixos/hosts/`.

# CHECKS

Before asking anything, the installer checks that at least 2 GiB of memory is free: less, and the install gets killed halfway (a desktop live ISO on a small VM is the usual cause; the minimal installer leaves far more free). Once a host is picked, it asks the binary caches how much that host installs (metadata only, nothing is downloaded) and offers only disks of at least that size plus a quarter.

# KEYS

Arrow keys move, Enter picks, Esc or Ctrl-C quits. Inside a change made from the review screen, Esc goes back to the review screen instead.

# REVIEW

Before anything is erased, every answer is listed. Pick a line to change it:

| Line | Picking it |
|---|---|
| Install | asks to confirm, then erases the listed disks and installs |
| Host | picks another host (asks for disks again if it declares different ones) |
| Disk *name* | picks another device for that disk |
| Passphrase, Password | asks for them again |
| Start over | forgets every answer |
| Quit | stops; the next run offers to resume |

# RESUME

Quitting (from the review screen, with Esc or Ctrl-C, or because the install failed) keeps the host and disk choices in `$XDG_RUNTIME_DIR/dotfiles-install`. That directory is in RAM, readable only by you, and gone after a reboot. The next run offers **Resume** or **Start over**. Secrets are never kept: on resume the passphrase and password are asked again. A resumed install always starts from a freshly formatted disk.

# ENVIRONMENT

Any question can be answered up front. A question that is answered is not asked; the review screen still shows the answer and can change it. Without a terminal, every question must be answered here, or the command stops and names the variable it needs.

| Variable | Answers |
|---|---|
| `DOTFILES_HOST` | the host, a directory under `nixos/hosts/` |
| `DOTFILES_DISKS` | the disks, `name=/dev/device`, comma-separated if a host has several, e.g. `main=/dev/nvme0n1` |
| `DOTFILES_LUKS_PASSPHRASE_FILE` | a file holding the disk-encryption passphrase |
| `DOTFILES_PASSWORD_HASH_FILE` | a file holding a password hash, from `mkpasswd -m yescrypt` |
| `DOTFILES_YES=1` | skips resume, the review and the erase confirmation |
| `DOTFILES_VERBOSE=1` | full build output instead of spinners |
| `DOTFILES_DEBUG=1` | verbose, plus a trace of every command |

Secrets are only read from files, never from variables: a variable's value ends up in shell history and in `/proc`.

# EXAMPLES

Switch an installed system without questions:

```
DOTFILES_HOST=personal nix run github:rezarajan/dotfiles
```

Install with no questions at all:

```
mkpasswd -m yescrypt > /tmp/hash
printf %s 'disk passphrase' > /tmp/pass
DOTFILES_HOST=workstation DOTFILES_DISKS=main=/dev/nvme0n1 DOTFILES_YES=1 \
DOTFILES_LUKS_PASSPHRASE_FILE=/tmp/pass DOTFILES_PASSWORD_HASH_FILE=/tmp/hash \
nix --extra-experimental-features 'nix-command flakes' run github:rezarajan/dotfiles
```

Use a local checkout instead of GitHub: `nix run ~/git/dotfiles`.

# EXIT STATUS

0 when installed or switched, or after Quit (or Esc) on the review screen; 130 after Ctrl-C; 1 otherwise, including Esc during the first questions.
