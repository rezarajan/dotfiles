# Personal use without the development stack: gaming, media, NVIDIA, Plasma.
{ kernels, ... }:

{
  imports = [ ../workstation/hardware.nix ];

  dotfiles.host = {
    profiles.personal.enable = true;
    nvidia.enable = true;
  };

  boot.kernelPackages = kernels.cachyos.linuxPackages-cachyos-latest-zen4;
}
