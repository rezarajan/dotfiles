# Personal use without the development stack: gaming, media, CachyOS tuning.
# Defaults to the workstation's hardware (it is the same box, minus the dev
# stack); change the disk/kernel/nvidia lines to install it on another one.
{ ... }:

{
  imports = [ ../workstation/hardware.nix ];

  dotfiles.host = {
    profiles.personal.enable = true;
    nvidia.enable = true;
    cachyos.kernel = "latest-zen4"; # "latest-x86_64-v3" runs on any CPU since ~2015
    disk.device = "/dev/disk/by-id/nvme-Sabrent_SB-RKT4P-2TB_4P836369801791";
  };
}
