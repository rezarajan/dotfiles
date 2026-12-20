# `nix run <this flake>` — one command, two journeys, picked by where it runs:
#
#   NixOS installer  install: asks host, disk(s), disk passphrase and login
#                    password, then partitions, formats and installs.
#   installed NixOS  switch: asks host, then `nixos-rebuild switch`. Never
#                    touches the disk (every host shares one disk layout).
#
# Hosts, disks, user and binary caches all come from the flake itself.
{
  writeShellApplication,
  mkpasswd,
  jq,
  util-linux,
  coreutils,
  flake,
  hosts,
}:

writeShellApplication {
  name = "dotfiles";
  runtimeInputs = [
    mkpasswd
    jq
    util-linux
    coreutils
  ];
  text = ''
    flake=${flake}
    nix() { command nix --extra-experimental-features 'nix-command flakes' "$@"; }
    ask_secret() { # $1: prompt -> stdout, asked twice
      local a b
      while :; do
        read -rsp "$1: " a && echo >&2
        read -rsp "$1 (again): " b && echo >&2
        [ -n "$a" ] && [ "$a" = "$b" ] && break
        echo "Empty or not matching, try again." >&2
      done
      printf '%s' "$a"
    }

    echo "Host:"
    select host in ${toString hosts}; do [ -n "$host" ] && break; done

    # ── installed system: switch configuration, nothing else ──────────────
    if ! grep -qx 'VARIANT_ID=installer' /etc/os-release; then
      exec sudo nixos-rebuild switch --flake "$flake#$host"
    fi

    # ── installer: install from scratch ───────────────────────────────────
    echo "Reading $host's configuration..."
    info=$(nix eval --json "$flake#nixosConfigurations.$host.config" --apply 'c: {
      user = c.dotfiles.host.user;
      encrypt = c.dotfiles.host.disk.encrypt;
      disks = builtins.attrNames c.disko.devices.disk;
      substituters = c.nix.settings.substituters ++ (c.nix.settings.extra-substituters or [ ]);
      keys = c.nix.settings.trusted-public-keys ++ (c.nix.settings.extra-trusted-public-keys or [ ]);
    }')
    user=$(jq -r .user <<<"$info")

    # every disk the host declares, mapped to a device; never the installer's own
    live=$(lsblk -no PKNAME "$(findmnt -no SOURCE /iso 2>/dev/null || true)" 2>/dev/null || true)
    # (majors excluded: 1 ram, 2 floppy, 7 loop, 11 cd-rom)
    mapfile -t devices < <(lsblk -dpno NAME,SIZE,MODEL -e 1,2,7,11 | grep -v "^/dev/$live " || true)
    mapping="" chosen=""
    for name in $(jq -r '.disks[]' <<<"$info"); do
      echo "Disk for \"$name\" (ALL DATA ON IT WILL BE ERASED):"
      select dev in "''${devices[@]}"; do [ -n "$dev" ] && break; done
      mapping+="disko.devices.disk.\"$name\".device = \"''${dev%% *}\"; "
      chosen+="$name=''${dev%% *} "
    done

    if [ "$(jq -r .encrypt <<<"$info")" = true ]; then
      ask_secret "Disk encryption passphrase" > /tmp/luks-passphrase
      chmod 600 /tmp/luks-passphrase
    fi
    hash=$(ask_secret "Password for $user" | mkpasswd -m yescrypt --stdin)

    echo
    echo "Installing $host onto: $chosen"
    read -rp "Type 'yes' to erase and install: " ok
    [ "$ok" = yes ] || { echo "Aborted."; exit 1; }

    # 1. partition, format and mount at /mnt (the host's own disko layout,
    #    with the chosen devices)
    disko=$(nix build --impure --no-link --print-out-paths --expr "
      ((builtins.getFlake \"path:$flake\").nixosConfigurations.$host.extendModules {
        modules = [ { $mapping } ];
      }).config.system.build.diskoScript")
    sudo "$disko"

    # 2. build and install straight onto the target's store (not into RAM)
    sudo nixos-install --flake "$flake#$host" --no-root-passwd --no-channel-copy \
      --option extra-substituters "$(jq -r '.substituters | join(" ")' <<<"$info")" \
      --option extra-trusted-public-keys "$(jq -r '.keys | join(" ")' <<<"$info")"

    # 3. the login password
    printf '%s:%s\n' "$user" "$hash" | sudo nixos-enter --root /mnt -c 'chpasswd -e'

    sudo rm -f /tmp/luks-passphrase
    sudo umount -R /mnt
    echo "Done. Remove the USB stick and reboot."
  '';
}
