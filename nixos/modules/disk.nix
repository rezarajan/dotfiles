# The disk, declared with disko: GPT, a FAT /boot (Limine reads FAT), and
# btrfs on LUKS with the CachyOS install's subvolume layout plus @nix.
#
# disko formats ONLY when you run it (installation, `nix run .#dev-vm`); on a
# running system this module just generates fileSystems / boot.initrd.luks.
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
  options.dotfiles.host.disk = {
    device = lib.mkOption {
      type = lib.types.str;
      example = "/dev/disk/by-id/nvme-Samsung_SSD_990_PRO_2TB_S000000000000";
      description = ''
        The disk to install onto (it is ERASED by disko at install time).
        Use a stable /dev/disk/by-id/ path.
      '';
    };

    encrypt = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        LUKS-encrypt the btrfs partition (as the CachyOS install is). The
        passphrase is read from /tmp/luks-passphrase at install time only.
      '';
    };

    espSize = lib.mkOption {
      type = lib.types.str;
      default = "4G"; # room for many kernel generations (CachyOS used 4G too)
      description = "Size of the EFI system partition mounted at /boot.";
    };
  };

  config.disko.devices.disk.main = {
    type = "disk";
    inherit (cfg) device;
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = cfg.espSize;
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
