# The disk, declared with disko: GPT, a FAT /boot (Limine reads FAT), and
# btrfs on LUKS. The SAME layout for every host, so switching an installed
# machine between hosts never changes its storage.
#
# disko formats ONLY at install time (`nix run` from the installer) or for a
# throwaway VM; on a running system this module just generates fileSystems
# and boot.initrd.luks.
#
# Snapshots: the snapper configs (./snapper.nix) keep / in /.snapshots and
# /home in /home/.snapshots, nested subvolumes created at boot. /nix, /var/log,
# /var/cache and /var/tmp are their own subvolumes so they never end up in a
# snapshot of /.
{ config, lib, ... }:

let
  cfg = config.dotfiles.host.disk;
  mountOptions = [
    "compress=zstd:1"
    "noatime"
  ];
  subvol = mountpoint: { inherit mountpoint mountOptions; };

  btrfs = {
    type = "btrfs";
    extraArgs = [ "-f" ];
    subvolumes = {
      "@" = subvol "/";
      "@home" = subvol "/home";
      "@root" = subvol "/root";
      "@srv" = subvol "/srv";
      "@cache" = subvol "/var/cache";
      "@log" = subvol "/var/log";
      "@tmp" = subvol "/var/tmp";
      "@nix" = subvol "/nix";
    };
  };
in
{
  # Off only for throwaway VMs (./vm.nix); real installs are always encrypted.
  # The passphrase is read from /tmp/luks-passphrase at install time only.
  options.dotfiles.host.disk.encrypt = lib.mkOption {
    type = lib.types.bool;
    default = true;
    internal = true;
  };

  config.disko.devices.disk.main = {
    type = "disk";
    # The device is given at install time, never stored here:
    #   disko-install --flake .#<host> --disk main /dev/<disk>
    # The installed system finds its partitions by label.
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "4G"; # room for many generations
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        root = {
          size = "100%";
          content =
            if cfg.encrypt then
              {
                type = "luks";
                name = "cryptroot";
                passwordFile = "/tmp/luks-passphrase";
                settings = {
                  allowDiscards = true;
                  # unlock with the TPM once enrolled (systemd-cryptenroll
                  # --tpm2-device=auto), the passphrase otherwise
                  crypttabExtraOpts = [
                    "tpm2-device=auto"
                    "tries=3"
                  ];
                };
                content = btrfs;
              }
            else
              btrfs;
        };
      };
    };
  };
}
