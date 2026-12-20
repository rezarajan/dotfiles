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
# A machine's own files (its hardware report and name) go to its /etc/nixos
# (modules/hardware.nix), never to this repo.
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
    flake=${flake} facter=${nixos-facter}/bin/nixos-facter
    hosts=(${toString hosts}) homes=(${toString homes})
    export NIX_CONFIG="''${NIX_CONFIG:-}"$'\nextra-experimental-features = nix-command flakes\naccept-flake-config = true'
    [ "''${1:-}" != --help ] || exec glow -p ${./usage.md}

    run() { gum style --faint "› $*" >&2; "$@"; } # every command is shown: the manual route
    twice() { local a b; a=$(gum input --password --header "$1"); b=$(gum input --password --header "$1 (again)")
      [ -n "$a" ] && [ "$a" = "$b" ] || { echo "Not matching." >&2; exit 1; }; printf '%s' "$a"; } # a typo here locks the disk
    pick() { env=''${DOTFILES_HOST:-$(gum choose --header Environment "''${hosts[@]}")}; }
    user() { nix eval --raw "$flake#nixosConfigurations.$env.config.dotfiles.host.user"; }
    disk() { "$@" lsblk -dpno PATH,SIZE,MODEL -e 1,2,7,11 | gum choose --header "Disk (erased)" | cut -d' ' -f1; }
    trap 'rm -f /tmp/luks-passphrase' EXIT

    if grep -qx VARIANT_ID=installer /etc/os-release 2>/dev/null; then actions=("Install this machine")
    elif [ -e /etc/NIXOS ]; then actions=("Switch environment")
    fi
    [ -e /etc/nixos/facter.json ] || actions+=("Set up the home environment") # not on a machine running one
    actions+=("Install another machine")

    case $(gum choose --header dotfiles "''${actions[@]}") in
    "Install this machine")
      pick; name=$(gum input --header "Machine name" --value "$env"); disk=''${DOTFILES_DISK:-$(disk)}
      gum confirm --default=false "Erase $disk and install $env as $name?" || exit 0
      (umask 077; twice "Disk encryption passphrase" >/tmp/luks-passphrase)
      run sudo "$facter" -o /tmp/facter.json
      run sudo "$(run env DOTFILES_DISK="$disk" nix build --impure --no-link --print-out-paths "$flake#nixosConfigurations.$env.config.system.build.diskoScript")"
      run sudo install -D -m 644 /tmp/facter.json /mnt/etc/nixos/facter.json
      echo "$name" | run sudo tee /mnt/etc/nixos/hostname
      run sudo env DOTFILES_ROOT=/mnt nixos-install --impure --flake "$flake#$env" --no-root-passwd --no-channel-copy
      run sudo nixos-enter --root /mnt -c "passwd $(user)"
      run sudo umount -R /mnt ;;
    "Install another machine")
      target=''${DOTFILES_TARGET:-$(gum input --header "Address (booted from the NixOS installer, password set with passwd)")}
      [[ $target == *@* ]] || target=nixos@$target
      SSHPASS=$(gum input --password --header "Password of $target"); export SSHPASS # once, not per connection
      ssh=(sshpass -e ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "$target")
      pick; name=$(gum input --header "Machine name" --value "$env"); disk=''${DOTFILES_DISK:-$(disk "''${ssh[@]}")}
      gum confirm --default=false "Erase $disk on $target and install $env as $name?" || exit 0
      (umask 077; twice "Disk encryption passphrase" >/tmp/luks-passphrase)
      files=$(mktemp -d); mkdir -p "$files/etc/nixos"; echo "$name" >"$files/etc/nixos/hostname"
      run env DOTFILES_DISK="$disk" DOTFILES_ROOT="$files" nixos-anywhere --flake "$flake#$env" --target-host "$target" \
        --env-password --option pure-eval false --generate-hardware-config nixos-facter "$files/etc/nixos/facter.json" \
        --extra-files "$files" --disk-encryption-keys /tmp/luks-passphrase /tmp/luks-passphrase --phases kexec,disko,install
      run "''${ssh[@]}" -t sudo nixos-enter --root /mnt -c "'passwd $(user)'"
      run "''${ssh[@]}" sudo reboot || true ;;
    "Switch environment")
      pick # the first time adopts this NixOS: its hardware and name are recorded, its disks kept
      [ -e /etc/nixos/facter.json ] || run sudo "$facter" -o /etc/nixos/facter.json
      [ -e /etc/nixos/hostname ] || hostname | run sudo tee /etc/nixos/hostname
      run sudo nixos-rebuild switch --impure --flake "$flake#$env" ;;
    "Set up the home environment")
      run home-manager switch --flake "$flake#''${DOTFILES_HOME:-$(gum choose --header Home "''${homes[@]}")}" ;;
    esac
  '';
}
