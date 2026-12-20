# Kernel sources, each exposed as its own upstream namespace. Hosts pick one
# with the plain NixOS option:
#
#   boot.kernelPackages = kernels.<source>.<anything that source provides>;
#
# Unset, a host runs nixpkgs' default kernel. A new source is a new attribute.
{ pkgs, inputs, ... }:

{
  # CachyOS kernels (github:xddxdd/nix-cachyos-kernel). `pinned` builds against
  # that flake's own nixpkgs, which is what its binary cache holds.
  nixpkgs.overlays = [ inputs.nix-cachyos-kernel.overlays.pinned ];
  nix.settings = {
    extra-substituters = [ "https://cache.lantian.pub/lantian" ];
    extra-trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
  };

  _module.args.kernels = {
    cachyos = pkgs.cachyosKernels;
    nixos = pkgs.linuxKernel.packages;
  };
}
