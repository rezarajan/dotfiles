# Development + personal use: gaming, NVIDIA, Plasma.
{ kernels, ... }:

{
  imports = [ ./hardware.nix ];

  dotfiles.host = {
    profiles.dev.enable = true;
    profiles.personal.enable = true;
    nvidia.enable = true;
  };

  boot.kernelPackages = kernels.cachyos.linuxPackages-cachyos-latest-zen4;
}
