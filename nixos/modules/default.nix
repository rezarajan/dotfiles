# Every NixOS host imports all of this; what is active is decided by the
# options in ./options.nix, which each host (../hosts/<name>) sets.
{ inputs, ... }:

{
  imports = [
    inputs.disko.nixosModules.disko
    inputs.home-manager.nixosModules.home-manager
    ./options.nix
    ./base.nix
    ./disk.nix
    ./snapper.nix
    ./boot.nix
    ./tailscale.nix
    ./users.nix
    ./home.nix
    ./desktop.nix
    ./dev.nix
    ./gaming.nix
    ./kernels.nix
    ./tuning.nix
    ./nvidia.nix
    ./vm.nix
  ];
}
