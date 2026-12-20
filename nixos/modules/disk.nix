# The disk, declared with disko: GPT, a FAT /boot (Limine reads FAT), and
# btrfs on LUKS. The SAME layout for every environment, so switching a machine
# between environments never changes its storage.
#
# The install disk is given only while installing (DOTFILES_DISK); the running
# system finds its partitions by label. A NixOS that adopted an environment
# without a reinstall keeps its own disks instead (./hardware.nix). disko
# formats only at install time.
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
  # Off only for throwaway test evaluations; real installs are always
  # encrypted. The passphrase is read from /tmp/luks-passphrase at install time.
  options.dotfiles.host.disk.encrypt = lib.mkOption {
    type = lib.types.bool;
    default = true;
    internal = true;
  };

  config.disko.devices.disk.main = lib.mkIf cfg.managed {
    type = "disk";
    # the installed system finds its partitions by label; the device matters
    # only to disko, at install time
    device = lib.mkDefault (
      let
        given = builtins.getEnv "DOTFILES_DISK";
      in
      if given != "" then given else "/dev/null"
    );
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
