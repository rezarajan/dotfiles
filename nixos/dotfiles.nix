# `nix run <this flake>`: a menu over the upstream tools, so nobody types a
# long command. Each action asks a few questions, then runs plain upstream
# commands, each printed first (the manual route; also ./usage.md, --help).
#
#   install this machine     from its NixOS installer: nixos-facter, disko,
#                            nixos-install
#   install another machine  from anywhere with Nix: nixos-anywhere builds
#                            here and installs over SSH (little target memory)
#   switch environment       on a NixOS; the first time also adopts it,
#                            keeping its disks: nixos-rebuild switch
#   set up home              home-manager switch
#
# An installed machine has ONE copy of the repo: /etc/nixos, a clone (root,
# group-writable for wheel). Its own files, nixos/machines/<hostname>/, are
# staged there and never committed, so afterwards it is just
#   git -C /etc/nixos pull && sudo nixos-rebuild switch
{
  writeShellApplication,
  gum,
  glow,
  util-linux,
  coreutils,
  openssh,
  sshpass,
  nixos-anywhere,
  nixos-facter,
  home-manager,
  flake,
  hosts,
  homes,
  remote,
}:

writeShellApplication {
  name = "dotfiles";
  runtimeInputs = [
    gum
    glow
    util-linux
    coreutils
    openssh
    sshpass
    nixos-anywhere
    home-manager
  ];
  text = ''
    flake=${flake} facter=${nixos-facter}/bin/nixos-facter remote=${remote}
    hosts=(${toString hosts}) homes=(${toString homes})
    export NIX_CONFIG="''${NIX_CONFIG:-}"$'\nextra-experimental-features = nix-command flakes\naccept-flake-config = true'
    [ "''${1:-}" != --help ] || exec glow -p ${./usage.md}

    run() { gum style --faint "› $*" >&2; "$@"; } # every command is shown: the manual route
    die() { echo "$*" >&2; exit 1; }
    twice() { local a b; a=$(gum input --password --header "$1"); b=$(gum input --password --header "$1 (again)")
      [ -n "$a" ] && [ "$a" = "$b" ] || die "Not matching."; printf '%s' "$a"; } # a typo here locks the disk
    pick() { env=''${DOTFILES_HOST:-$(gum choose --header Environment "''${hosts[@]}")}; }
    user() { nix eval --raw "$flake#nixosConfigurations.$env.config.dotfiles.host.user"; }
    disk() { "$@" lsblk -dpno PATH,SIZE,MODEL -e 1,2,7,11 | gum choose --header "Disk (erased)" | cut -d' ' -f1; }
    trap 'rm -f /tmp/luks-passphrase' EXIT
    # the machine's directory in a clone: its environment (+ nix), staged, never committed
    machine() { # CLONE NAME [NIX]
      mkdir -p "$1/nixos/machines/$2"; echo "$env" >"$1/nixos/machines/$2/environment"
      [ -z "''${3:-}" ] || echo "$3" >"$1/nixos/machines/$2/default.nix"
      run git -c safe.directory="$1" -C "$1" add -f "nixos/machines/$2"; }
    # the one copy: root-owned, group-writable for wheel (edit and pull without sudo)
    # shellcheck disable=SC2016 # run by `sh -c ... DIR`, where $0 is DIR
    shared='chgrp -R wheel "$0" && chmod -R g+w "$0" && find "$0" -type d -exec chmod g+s {} + && git -c safe.directory="$0" -C "$0" config core.sharedRepository group'
    # Everything an install needs to succeed is checked before anything is
    # built or erased. $@ runs commands on the target (empty: here).
    prepare() {
      gum style --faint "› checking: firmware, memory, the environment and its size (nix build --dry-run), the disk" >&2
      "$@" test -d /sys/firmware/efi || die "Booted in legacy BIOS mode: boot it in UEFI mode (the bootloader is UEFI-only)."
      [ $# -gt 0 ] || [ "$(awk '/^MemAvailable:/ { print $2 }' /proc/meminfo)" -ge 4194304 ] ||
        die "Less than 4 GiB of memory free: give this machine more, or install it from another machine."
      # metadata only: fails here if the environment does not evaluate or the caches are unreachable
      size=$(nix build --dry-run "$flake#nixosConfigurations.$env.config.system.build.toplevel" 2>&1 |
        sed -n 's/.*, \(.*\) unpacked).*/\1/p' | tr -d ' B') || die "The environment $env does not build."
      [ $(($(numfmt --from=iec-i "''${size:-0}") * 5 / 4)) -le "$("$@" lsblk -bdno SIZE "$disk")" ] ||
        die "$disk is too small for $env: it installs $size, plus room for updates and snapshots."
      # a failed install leaves this layout behind; mounting it keeps every package already downloaded
      if "$@" lsblk -no PARTLABEL "$disk" | grep -qx disk-main-root &&
        gum confirm "$disk holds an unfinished install. Continue it, keeping what it downloaded? (No erases it.)"; then
        mode=mount
      else
        gum confirm --default=false "Erase $disk and install $env as $name?" || exit 0; mode=disko
      fi
    }

    if grep -qx VARIANT_ID=installer /etc/os-release 2>/dev/null; then actions=("Install this machine")
    elif [ -e /etc/NIXOS ]; then actions=("Switch environment")
    else actions=("Set up the home environment"); fi
    actions+=("Install another machine")

    case $(gum choose --header dotfiles "''${actions[@]}") in
    "Install this machine")
      pick; name=$(gum input --header "Machine name" --value "$env"); disk=''${DOTFILES_DISK:-$(disk)}
      prepare
      (umask 077; twice "Disk encryption passphrase" >/tmp/luks-passphrase)
      clone=$(mktemp -d)/nixos; run git clone -q "$remote" "$clone"
      machine "$clone" "$name" "{ disko.devices.disk.main.device = \"$disk\"; }"
      run sudo "$facter" -o "$clone/nixos/machines/$name/facter.json"; run git -C "$clone" add -f "nixos/machines/$name"
      run sudo "$(run nix build --no-link --print-out-paths "$clone#nixosConfigurations.$name.config.system.build.''${mode}Script")"
      run sudo cp -a "$clone" /mnt/etc/ && run sudo chown -R root /mnt/etc/nixos && run sudo sh -c "$shared" /mnt/etc/nixos
      run sudo nixos-install --flake "/mnt/etc/nixos#$name" --no-root-passwd --no-channel-copy --option accept-flake-config true
      run sudo nixos-enter --root /mnt -c "passwd $(user)"
      run sudo umount -R /mnt ;;
    "Install another machine")
      target=''${DOTFILES_TARGET:-$(gum input --header "Address (booted from the NixOS installer, password set with passwd)")}
      [[ $target == *@* ]] || target=nixos@$target
      SSHPASS=$(gum input --password --header "Password of $target"); export SSHPASS # once, not per connection
      ssh=(sshpass -e ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "$target")
      pick; name=$(gum input --header "Machine name" --value "$env"); disk=''${DOTFILES_DISK:-$(disk "''${ssh[@]}")}
      prepare "''${ssh[@]}"
      (umask 077; twice "Disk encryption passphrase" >/tmp/luks-passphrase)
      clone=$(mktemp -d)/nixos; run git clone -q "$remote" "$clone"
      machine "$clone" "$name" "{ disko.devices.disk.main.device = \"$disk\"; }"
      run nixos-anywhere --flake "path:$clone#$name" --target-host "$target" --env-password \
        --generate-hardware-config nixos-facter "$clone/nixos/machines/$name/facter.json" \
        --disk-encryption-keys /tmp/luks-passphrase /tmp/luks-passphrase --disko-mode "$mode" --phases kexec,disko,install
      run git -C "$clone" add -f "nixos/machines/$name"
      tar -C "$(dirname "$clone")" -cf - nixos | run "''${ssh[@]}" sudo tar -C /mnt/etc --no-same-owner -xf -
      run "''${ssh[@]}" sudo sh -c "'$shared'" /mnt/etc/nixos
      run "''${ssh[@]}" -t sudo nixos-enter --root /mnt -c "'passwd $(user)'"
      run "''${ssh[@]}" sudo reboot || true ;;
    "Switch environment")
      name=$(hostname) old=/etc/nixos.before-dotfiles
      if [ ! -d /etc/nixos/.git ]; then # first time: adopt this NixOS (its old /etc/nixos is kept)
        run sudo mv /etc/nixos "$old" && run sudo git clone -q "$remote" /etc/nixos && run sudo sh -c "$shared" /etc/nixos
        pick; m=/etc/nixos/nixos/machines/$name; mkdir -p "$m"
        if [ -e "$old/facter.json" ]; then cp "$old/facter.json" "$m/"; else run sudo "$facter" -o "$m/facter.json"; fi
        if [ -e "$old/hardware-configuration.nix" ]; then # installed some other way: it keeps its own disks
          cp "$old/hardware-configuration.nix" "$m/"
          machine /etc/nixos "$name" '{ imports = [ ./hardware-configuration.nix ]; dotfiles.host.disk.managed = false; }'
        else machine /etc/nixos "$name"; fi
      else pick; machine /etc/nixos "$name"; fi
      run sudo nixos-rebuild switch ;;
    "Set up the home environment")
      run home-manager switch --flake "$flake#''${DOTFILES_HOME:-$(gum choose --header Home "''${homes[@]}")}" ;;
    esac
  '';
}
