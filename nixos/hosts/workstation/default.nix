# Development + personal use: gaming, media, Plasma.
# The kernel is CachyOS's, built for this machine's CPU (../../modules/kernels.nix).
{ kernels, ... }:

{
  dotfiles.host.profiles = {
    dev.enable = true;
    personal.enable = true;
  };

  boot.kernelPackages = kernels.cachyos.linuxPackages-cachyos-latest;
}
