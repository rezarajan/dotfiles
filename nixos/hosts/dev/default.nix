# Pure development, GUI apps included, made to run as a VM:
#
#   nix run ~/git/dotfiles#dev-vm        throwaway QEMU VM (real btrfs layout)
#   virt-manager / bare metal            install with disko (readme.md)
{ modulesPath, ... }:

{
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

  dotfiles.host = {
    profiles.dev.enable = true;
    vm.enable = true;
  };

  nixpkgs.hostPlatform = "x86_64-linux";
}
