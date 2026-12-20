# Snapper on every machine with this repo's disk layout: snapshots of / and /home, plus pre/post snapshot pairs
# around every `nixos-rebuild switch|test` — the NixOS counterpart of snap-pac,
# which brackets every pacman transaction on the CachyOS install.
#
#   snapper list                       root: one pre/post pair per rebuild
#   snapper -c home list               home: hourly timeline
#   snapper status 41..42              what a rebuild changed under / (/etc, /var/lib, ...)
#   snapper undochange 41..42 <file>   put one file back
#
# Snapshots live on the same disk: they are an undo button, NOT a backup.
# System rollback is still NixOS generations (Limine's boot menu); what
# snapper adds is the mutable state a generation does not capture.
#
# How the rebuild hooks work. switch-to-configuration exports NIXOS_ACTION
# (switch/test/boot/dry-activate) to the activation script it runs.
#   pre:  an activation snippet ordered before `etc` (i.e. before the new /etc
#         is swapped in) takes a `pre` snapshot, for switch/test only.
#   post: that snippet also starts a transient unit (systemd-run, so it works
#         on the very first switch, before any daemon-reload) which waits for
#         switch-to-configuration — the activation script's parent — to exit,
#         i.e. after activation AND the unit restarts, then takes the matching
#         `post` snapshot. A path unit on /run/current-system cannot do this:
#         its inotify watch follows the symlink, so relinking it goes unseen.
# Boot-time activation has no NIXOS_ACTION, and `boot` never activates.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  snapper = "${pkgs.snapper}/bin/snapper";

  # $1: PID of switch-to-configuration, $2: the pre snapshot's number
  postRebuild = pkgs.writeShellScript "snapper-post-rebuild" ''
    ${pkgs.coreutils}/bin/tail --pid="$1" -f /dev/null
    ${snapper} --no-dbus -c root create --type post --pre-number "$2" \
      --cleanup-algorithm number \
      --description "nixos-rebuild -> $(${pkgs.coreutils}/bin/readlink /run/current-system | ${pkgs.gnused}/bin/sed 's#^/nix/store/##')"
  '';
in
# only on this repo's btrfs layout (./disk.nix); an adopted machine keeps its own
lib.mkIf config.dotfiles.host.disk.managed {
  services.snapper = {
    snapshotRootOnBoot = false;
    configs = {
      # As configured on the CachyOS install: no timeline for /, number
      # cleanup of the rebuild pairs (snap-pac's pacman pairs there).
      root = {
        SUBVOLUME = "/";
        FSTYPE = "btrfs";
        SPACE_LIMIT = "0.5";
        FREE_LIMIT = "0.2";
        NUMBER_CLEANUP = true;
        NUMBER_MIN_AGE = 1800;
        NUMBER_LIMIT = 50;
        NUMBER_LIMIT_IMPORTANT = 15;
        TIMELINE_CREATE = false;
        TIMELINE_CLEANUP = true;
        EMPTY_PRE_POST_CLEANUP = true;
        EMPTY_PRE_POST_MIN_AGE = 1800;
      };
      # People's files: hourly, thinned out over two weeks.
      home = {
        SUBVOLUME = "/home";
        FSTYPE = "btrfs";
        ALLOW_USERS = [ config.dotfiles.host.user ];
        SYNC_ACL = true;
        TIMELINE_CREATE = true;
        TIMELINE_CLEANUP = true;
        TIMELINE_MIN_AGE = 1800;
        TIMELINE_LIMIT_HOURLY = 12;
        TIMELINE_LIMIT_DAILY = 14;
        TIMELINE_LIMIT_WEEKLY = 4;
        TIMELINE_LIMIT_MONTHLY = 0;
        TIMELINE_LIMIT_YEARLY = 0;
      };
    };
  };

  # The snapshot directories are subvolumes nested in the ones they snapshot,
  # so a snapshot never contains earlier snapshots. "v" creates a subvolume;
  # at boot, so it exists before the first snapper run on a fresh install.
  systemd.tmpfiles.rules = [
    "v /.snapshots 0750 root root -"
    "v /home/.snapshots 0750 root root -"
  ];

  # ── pre: before the new /etc goes live ──────────────────────────────────
  system.activationScripts.snapperPreRebuild = {
    deps = [ "specialfs" ];
    text = ''
      case "''${NIXOS_ACTION:-}" in
        switch|test)
          if [ -d /.snapshots ]; then
            from="$(readlink /run/current-system 2>/dev/null || echo none)"
            if num="$(${snapper} --no-dbus -c root create --type pre \
                  --print-number --cleanup-algorithm number \
                  --userdata important=no \
                  --description "nixos-rebuild $NIXOS_ACTION: ''${from#/nix/store/} -> ''${systemConfig#/nix/store/}")"; then
              ${pkgs.systemd}/bin/systemd-run --quiet --no-block --collect \
                --unit="snapper-post-rebuild-$num" \
                --description="Snapper post snapshot for nixos-rebuild (pre #$num)" \
                ${postRebuild} "$PPID" "$num" \
                || echo "snapper: could not schedule the post snapshot" >&2
            else
              echo "snapper: pre-rebuild snapshot failed (continuing)" >&2
            fi
          fi
          ;;
      esac
    '';
  };
  system.activationScripts.etc.deps = [ "snapperPreRebuild" ];

  environment.systemPackages = [ pkgs.snapper ];
}
