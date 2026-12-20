# This machine (Ryzen 9 7950X, RTX 4070, 64 GB), reproducing the CachyOS
# install: development + personal use, gaming, CachyOS tuning, NVIDIA, Plasma.
# Dual boot: Windows lives on the other NVMe and gets a Limine entry.
{ ... }:

{
  imports = [ ./hardware.nix ];

  dotfiles.host = {
    profiles.dev.enable = true;
    profiles.personal.enable = true;
    nvidia.enable = true;
    cachyos.kernel = "latest-zen4"; # CachyOS ran this box on its v4/zen4 repos
    # the 2 TB Sabrent (nvme0n1 today); the WD SN770 holds Windows, keep off it
    disk.device = "/dev/disk/by-id/nvme-Sabrent_SB-RKT4P-2TB_4P836369801791";
  };

  # Windows Boot Manager on the WD SN770's own ESP (PARTUUID below).
  boot.loader.limine.extraEntries = ''
    /Windows
        protocol: efi
        path: guid(2ade387a-3eb6-43a5-918b-00c37c1f74a2):/EFI/Microsoft/Boot/bootmgfw.efi
  '';

  # Dual boot: Windows keeps the hardware clock in local time unless told
  # otherwise; keep Linux on UTC and set Windows' RealTimeIsUniversal=1.
  time.hardwareClockInLocalTime = false;
}
