# Pure development, GUI apps included, made to run as a VM:
#
#   nix run ~/git/dotfiles#dev-vm        throwaway QEMU VM (real btrfs layout)
#   virt-manager / bare metal            install with disko (readme.md)
#
# No gaming, no CachyOS kernel: stock NixOS kernel, VM guest tools.
{ lib, modulesPath, ... }:

{
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

  dotfiles.host = {
    profiles.dev.enable = true;
    vm.enable = true;
    # a VM's disk is protected by its host; no passphrase prompt on boot
    disk.encrypt = false;
    disk.device = lib.mkDefault "/dev/vda";
  };

  nixpkgs.hostPlatform = "x86_64-linux";
}
