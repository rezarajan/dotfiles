# `nix run <this flake>`: install a host from the NixOS installer, or switch an
# installed NixOS to another host. What it asks, the review screen, resume and
# the DOTFILES_* variables are documented in ./usage.md, which is also its
# `--help` (rendered with glow) and its man page (`--man`, `man dotfiles`).
#
# Hosts, disks, user and binary caches all come from the flake itself.
{
  writeShellApplication,
  runCommand,
  symlinkJoin,
  gum,
  glow,
  lowdown,
  mkpasswd,
  jq,
  util-linux,
  coreutils,
  flake,
  hosts,
}:

let
  man = runCommand "dotfiles-man" { nativeBuildInputs = [ lowdown ]; } ''
    mkdir -p $out/share/man/man1
    lowdown -s -Tman -M title=dotfiles -M section=1 ${./usage.md} >$out/share/man/man1/dotfiles.1
  '';

  app = writeShellApplication {
    name = "dotfiles";
    runtimeInputs = [
      gum
      glow
      mkpasswd
      jq
      util-linux
      coreutils
    ];
    text = ''
        flake=${flake}
        hosts=(${toString hosts})
        export NIX_CONFIG="''${NIX_CONFIG:-}"$'\nextra-experimental-features = nix-command flakes'

        case "''${1:-}" in
          "") ;;
          -h | --help | help)
            # rendered in a pager on a terminal, plain markdown when piped
            if [ -t 1 ]; then exec glow -p ${./usage.md}; else exec cat ${./usage.md}; fi ;;
          --man | man)
            if command -v man >/dev/null; then exec man ${man}/share/man/man1/dotfiles.1; fi
            exec "$0" --help ;;
          *) echo "Unknown argument: $1 (see --help)" >&2; exit 1 ;;
        esac
      [ ! -t 0 ] || gum style --faint "All options, and how to answer every question up front: add -- --help to this command."

        # ── output ──────────────────────────────────────────────────────────────
        verbose=''${DOTFILES_VERBOSE:-} debug=''${DOTFILES_DEBUG:-}
        nixflags=() installflags=()
        [ -z "$debug" ] || { verbose=1; nixflags+=(--show-trace); installflags+=(--show-trace); set -x; }
        [ -z "$verbose" ] || { nixflags+=(-L); installflags+=(--log-format bar-with-logs); }

        log() { gum log --level "$1" "''${@:2}" >&2; }
        die() { log error "$@"; exit 1; }
        # step TITLE CMD...: a spinner (output shown only on failure), or the
        # command's full output when verbose or without a terminal
        step() {
          local title=$1; shift
          if [ -n "$verbose" ] || ! [ -t 2 ]; then
            log info "$title"; "$@"
          else
            gum spin --show-error --title "$title" -- "$@" >&2 # spinner on the terminal
          fi
        }
        # capture TITLE CMD...: step, and print the command's stdout
        capture() {
          local f; f=$(mktemp)
          # shellcheck disable=SC2016 # expanded by the inner sh
          step "$1" sh -c '"$@" >"$0"' "$f" "''${@:2}" || { rm -f "$f"; return 1; }
          cat "$f"; rm -f "$f"
        }
        # need VAR: a question is about to be asked; without a terminal, say
        # which variable answers it instead
        need() { [ -t 0 ] || die "No terminal to ask on; set $1."; }

        # ── questions ───────────────────────────────────────────────────────────
        D=$'\x1f' # gum choose: "label<D>value"
        is_host() { printf '%s\n' "''${hosts[@]}" | grep -qxF -- "$1"; }
        pick_host() { # [current]
          local sel=()
          [ -z "''${1:-}" ] || sel=(--selected "$1")
          gum choose --header "Host" --select-if-one "''${sel[@]}" "''${hosts[@]}"
        }
        secret() { # PROMPT -> stdout, asked twice
          local a b
          while :; do
            a=$(gum input --password --placeholder "" --header "$1") || return 1
            b=$(gum input --password --placeholder "" --header "$1 (again)") || return 1
            [ -n "$a" ] && [ "$a" = "$b" ] && break
            log warn "Empty or not matching, try again."
          done
          printf '%s' "$a"
        }
        password() { local p; p=$(secret "Password for $user") || return 1; printf '%s' "$p" | mkpasswd -m yescrypt --stdin; }

        # ── installed system: switch configuration, nothing else ────────────────
        host=''${DOTFILES_HOST:-}
        [ -z "$host" ] || is_host "$host" || die "DOTFILES_HOST=$host is not one of: ''${hosts[*]}"
        [ -e /etc/NIXOS ] || die "Run this from the NixOS installer, or on an installed NixOS."
        if ! grep -qx 'VARIANT_ID=installer' /etc/os-release; then
          [ -n "$host" ] || { need DOTFILES_HOST; host=$(pick_host); }
          # Only a machine installed with this layout can switch: every one of
          # the host's mount points must be mounted from that very device now.
          # Anything else (another distro's layout, a machine installed some
          # other way) would boot into missing disks.
          # shellcheck disable=SC2016 # a Nix expression, not shell
          layout=$(capture "Checking $host's disk layout against this machine" \
            nix eval --raw "''${nixflags[@]}" "$flake#nixosConfigurations.$host.config.fileSystems" \
            --apply 'fs: builtins.concatStringsSep "\n"
              (map (m: "''${m} ''${toString fs.''${m}.device}") (builtins.attrNames fs))')
          differs=""
          while read -r mp dev; do
            case $dev in /dev/*) ;; *) continue ;; esac
            src=$(findmnt -no SOURCE -M "$mp" 2>/dev/null || true)
            want=$(realpath -q "$dev" || true) have=$(realpath -q "''${src%%[*}" || true)
            [ -n "$want" ] && [ "$want" = "$have" ] || differs+=" $mp"
          done <<<"$layout"
          [ -z "$differs" ] || die "This machine's disks are not laid out like $host's (differs at:$differs)." \
            "Switching would leave it unbootable; install $host from the NixOS installer instead."
          sudo -v
          step "Switching to $host" sudo nixos-rebuild switch --flake "$flake#$host" "''${nixflags[@]}"
          log info "Now running $host."
          exit
        fi

        # ── installer: answers ──────────────────────────────────────────────────
        state=''${XDG_RUNTIME_DIR:-/tmp}/dotfiles-install # RAM only, never secrets
        declare -A disk=()                                 # disko name -> device
        names=() user="" encrypt="" info_host="" passphrase="" hash="" installed="" need=0

        set_disks() { # "a=/dev/x,b=/dev/y" [strict]
          local kv kvs
          IFS=, read -ra kvs <<<"$1"
          for kv in "''${kvs[@]}"; do
            if [[ $kv != *=?* ]]; then continue # no device chosen yet
            elif [ -b "''${kv#*=}" ]; then disk[''${kv%%=*}]=''${kv#*=}
            elif [ -n "''${2:-}" ]; then die "DOTFILES_DISKS: ''${kv#*=} is not a disk."
            else log warn "''${kv#*=} is gone; pick the disk again."
            fi
          done
        }
        disks_csv() { local n s=""; for n in "''${!disk[@]}"; do [ -z "''${disk[$n]}" ] || s+="$n=''${disk[$n]},"; done; printf '%s' "''${s%,}"; }
        save() { [ -z "$host" ] || (umask 077; printf 'DOTFILES_HOST=%s\nDOTFILES_DISKS=%s\n' "$host" "$(disks_csv)" >"$state"); }
        cleanup() { rm -f /tmp/luks-passphrase; [ -n "$installed" ] || save; }
        trap cleanup EXIT
        trap 'exit 130' INT TERM

        # ── preflight: memory ───────────────────────────────────────────────────
        # Evaluating a host and formatting the encrypted disk (cryptsetup's key
        # derivation alone takes up to 1 GiB) need about 2 GiB free; with less,
        # the kernel kills the install halfway.
        human() { numfmt --to=iec-i --suffix=B --format=%.1f "$1"; }
        free=$(( $(awk '/^MemAvailable:/ { print $2 }' /proc/meminfo) * 1024 ))
        [ "$free" -ge $((2 * 1024 ** 3)) ] || die "Only $(human "$free") of memory is free; installing needs at least 2 GiB." \
          "Give this machine more memory, or boot the minimal installer (it has no desktop)."

        # resume: only the host and disks were kept; the file is parsed, not run
        if [ -s "$state" ] && [ -t 0 ] && [ -z "''${DOTFILES_YES:-}" ]; then
          s_host="" s_disks=""
          while IFS='=' read -r k v; do
            case $k in
              DOTFILES_HOST) ! is_host "$v" || s_host=$v ;;
              DOTFILES_DISKS) s_disks=$v ;;
            esac
          done <"$state"
          if gum confirm "Resume: $s_host on $s_disks?" --affirmative Resume --negative "Start over"; then
            host=''${host:-$s_host}
            [ -n "''${DOTFILES_DISKS:-}" ] || [ -z "$s_disks" ] || set_disks "$s_disks"
          else
            rc=$?; [ "$rc" = 1 ] || exit "$rc"
            rm -f "$state"
          fi
        fi
        [ -z "''${DOTFILES_DISKS:-}" ] || set_disks "$DOTFILES_DISKS" strict
        [ -z "''${DOTFILES_LUKS_PASSPHRASE_FILE:-}" ] || passphrase=$(<"$DOTFILES_LUKS_PASSPHRASE_FILE")
        if [ -n "''${DOTFILES_PASSWORD_HASH_FILE:-}" ]; then
          hash=$(<"$DOTFILES_PASSWORD_HASH_FILE")
          [[ $hash == \$* ]] || die "DOTFILES_PASSWORD_HASH_FILE must hold a hash (mkpasswd), not a password."
        fi

        load_host() { # read the chosen host's user, encryption and disk names
          [ "$info_host" != "$host" ] || return 0
          local info n
          info=$(capture "Reading $host's configuration" nix eval --json "''${nixflags[@]}" \
            "$flake#nixosConfigurations.$host.config" --apply 'c: {
              user = c.dotfiles.host.user;
              encrypt = c.dotfiles.host.disk.encrypt;
              disks = builtins.attrNames c.disko.devices.disk;
              substituters = c.nix.settings.substituters ++ (c.nix.settings.extra-substituters or [ ]);
              keys = c.nix.settings.trusted-public-keys ++ (c.nix.settings.extra-trusted-public-keys or [ ]);
            }')
          user=$(jq -r .user <<<"$info")
          encrypt=$(jq -r .encrypt <<<"$info")
          substituters=$(jq -r '.substituters | join(" ")' <<<"$info")
          keys=$(jq -r '.keys | join(" ")' <<<"$info")
          mapfile -t names < <(jq -r '.disks[]' <<<"$info")
          for n in "''${!disk[@]}"; do printf '%s\n' "''${names[@]}" | grep -qxF -- "$n" || unset "disk[$n]"; done

          # preflight: disk size. A dry run asks the binary caches what the
          # install would write (metadata only, nothing is downloaded); a disk
          # needs that plus a quarter for updates, snapshots and /home.
          local fetch
          fetch=$(capture "Measuring $host" sh -c '"$@" 2>&1' _ nix build --dry-run "''${nixflags[@]}" \
            "$flake#nixosConfigurations.$host.config.system.build.toplevel" \
            --option extra-substituters "$substituters" --option extra-trusted-public-keys "$keys")
          fetch=$(sed -n 's/.* download, \(.*\) unpacked).*/\1/p' <<<"$fetch" | tr -d ' ' | sed 's/B$//')
          need=$(( $(numfmt --from=iec-i "''${fetch:-0}") * 5 / 4 ))
          info_host=$host
        }
        disk_bytes() { lsblk -bdno SIZE "$1"; }

        # every disk on the machine except the installer's own
        disk_options() {
          local live
          live=$(lsblk -pno PKNAME "$(findmnt -no SOURCE /iso 2>/dev/null || true)" 2>/dev/null || true)
          # (majors excluded: 1 ram, 2 floppy, 7 loop, 11 cd-rom)
          # (only disks big enough for the host)
          lsblk -Jbdpo NAME,SIZE,MODEL -e 1,2,7,11 | jq -r --arg live "$live" --arg d "$D" --argjson need "$need" \
            '.blockdevices[] | select(.name != $live and .size >= $need)
             | (.size / 1073741824 | floor | tostring + "G") as $size
             | "\(.name | . + " " * (16 - length))\($size | " " * (7 - length) + .)  \(.model // "")\($d)\(.name)"'
        }
        pick_disk() { # NAME -> device
          local opts o sel=()
          mapfile -t opts < <(disk_options)
          [ "''${#opts[@]}" -gt 0 ] || die "No disk here is big enough for $host: it needs $(human "$need")."
          for o in "''${opts[@]}"; do [ "''${o#*"$D"}" != "''${disk[$1]:-}" ] || sel=(--selected "''${o%%"$D"*}"); done
          gum choose --header "Disk for \"$1\" (everything on it will be erased)" \
            --label-delimiter "$D" "''${sel[@]}" "''${opts[@]}"
        }
        disk_label() { lsblk -dno SIZE,MODEL "$1" | tr -s ' '; }

        # ask whatever is still unanswered (Esc or Ctrl-C quits; answers are kept)
        fill() {
          local n v
          [ -n "$host" ] || { need DOTFILES_HOST; host=$(pick_host) || exit; }
          load_host
          for n in "''${!disk[@]}"; do # disks given up front, or resumed
            [ "$(disk_bytes "''${disk[$n]}")" -lt "$need" ] || continue
            [ -z "''${DOTFILES_DISKS:-}" ] ||
              die "DOTFILES_DISKS: ''${disk[$n]} is too small for $host, which needs $(human "$need")."
            log warn "''${disk[$n]} is too small for $host ($(human "$need") needed); pick another."
            unset "disk[$n]"
          done
          for n in "''${names[@]}"; do
            [ -n "''${disk[$n]:-}" ] || { need DOTFILES_DISKS; v=$(pick_disk "$n") || exit; disk[$n]=$v; }
          done
          if [ "$encrypt" = true ] && [ -z "$passphrase" ]; then
            need DOTFILES_LUKS_PASSPHRASE_FILE
            passphrase=$(secret "Disk encryption passphrase") || exit
          fi
          [ -n "$hash" ] || { need DOTFILES_PASSWORD_HASH_FILE; hash=$(password) || exit; }
        }
        targets() { local n s=""; for n in "''${names[@]}"; do s+="''${disk[$n]} "; done; printf '%s' "''${s% }"; }

        # every answer on one screen; picking a line asks that question again
        review() {
          local opts choice n v
          while :; do
            opts=("Install$D""install" "Host        $host$D""host")
            for n in "''${names[@]}"; do
              opts+=("Disk $n  ''${disk[$n]}  $(disk_label "''${disk[$n]}")$D""disk:$n")
            done
            [ "$encrypt" != true ] || opts+=("Passphrase  ••••••••$D""passphrase")
            opts+=("Password    ••••••••$D""password" "Start over$D""reset"
              "Quit (resume later; answers kept until reboot)$D""quit")
            choice=$(gum choose --label-delimiter "$D" "''${opts[@]}" \
              --header "Install $host for $user, erasing $(targets). Pick a line to change it.") || exit 0
            case $choice in
              install)
                gum confirm --default=false "Erase $(targets) and install $host?" \
                  --affirmative "Erase and install" --negative "Back" && return 0 ;;
              host) v=$(pick_host "$host") && host=$v && fill ;;
              disk:*) n=''${choice#disk:}; v=$(pick_disk "$n") && disk[$n]=$v ;;
              passphrase) v=$(secret "Disk encryption passphrase") && passphrase=$v ;;
              password) v=$(password) && hash=$v ;;
              reset) rm -f "$state"; host="" passphrase="" hash=""; disk=(); fill ;;
              quit) exit 0 ;;
            esac
          done
        }

        fill
        if [ -z "''${DOTFILES_YES:-}" ]; then need DOTFILES_YES; review; fi

        # ── installer: install ──────────────────────────────────────────────────
        mapping=""
        for n in "''${names[@]}"; do mapping+="disko.devices.disk.\"$n\".device = \"''${disk[$n]}\"; "; done

        # 1. partition, format and mount at /mnt: the host's own disko layout with
        #    the chosen devices. The passphrase file lives only for this step.
        disko=$(capture "Preparing the disk layout" nix build --impure --no-link --print-out-paths "''${nixflags[@]}" --expr "
          ((builtins.getFlake \"path:$flake\").nixosConfigurations.$host.extendModules {
            modules = [ { $mapping } ];
          }).config.system.build.diskoScript")
        [ "$encrypt" != true ] || (umask 077; printf '%s' "$passphrase" >/tmp/luks-passphrase)
        step "Partitioning and formatting $(targets)" sudo "$disko"
        rm -f /tmp/luks-passphrase

        # 2. build and install straight onto the target's store (not into RAM)
        step "Installing $host (this takes a while)" sudo nixos-install --flake "$flake#$host" \
          --no-root-passwd --no-channel-copy "''${installflags[@]}" \
          --option extra-substituters "$substituters" \
          --option extra-trusted-public-keys "$keys"

        # 3. the login password
        printf '%s:%s\n' "$user" "$hash" | sudo nixos-enter --root /mnt -c 'chpasswd -e' >/dev/null
        step "Unmounting" sudo umount -R /mnt

        installed=1
        rm -f "$state"
        gum style --border rounded --padding "0 2" --border-foreground 212 \
          "$host is installed." "Remove the USB stick and reboot."
    '';
  };
in
symlinkJoin {
  name = "dotfiles";
  paths = [
    app
    man
  ];
  passthru = { inherit man; };
  meta.mainProgram = "dotfiles";
}
