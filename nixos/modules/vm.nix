# Running as a VM guest, and the throwaway VM that `nix run .#dev-vm` boots.
{ config, lib, ... }:

let
  cfg = config.dotfiles.host;
in
lib.mkIf cfg.vm.enable {
  services.qemuGuest.enable = true;
  services.spice-vdagentd.enable = true; # clipboard + resize under virt-manager
  services.fwupd.enable = lib.mkForce false; # no firmware to update in a VM

  # The image disko builds for that VM (qcow2, so only used space is stored):
  # its 2G default cannot even hold the 4G ESP.
  disko.devices.disk.main.imageSize = "32G";

  # disko's vmWithDisko: the host's REAL disk layout (btrfs subvolumes,
  # snapper) in a QEMU VM, so the VM exercises the same storage stack.
  virtualisation.vmVariantWithDisko = {
    virtualisation = {
      memorySize = 8192;
      cores = 4;
    };
    # a known login for the throwaway VM only; never set on real installs
    users.users.${cfg.user}.initialPassword = "nixos";
    security.sudo.wheelNeedsPassword = false;
  };
}
