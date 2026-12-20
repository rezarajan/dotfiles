# VMs, two different things:
#
# 1. dotfiles.host.vm.enable: this host RUNS as a VM guest (the dev host).
# 2. vmVariantWithDisko: ANY host booted in a throwaway QEMU VM on its real
#    disk layout (disko formats a qcow2 image exactly like the install would),
#    for testing a host before installing it:
#
#      nix run .#dev-vm
#      nix run .#vm-workstation      (any host: vm-<name>)
#
#    The VM-only overrides below never reach a real install.
{ config, lib, ... }:

let
  cfg = config.dotfiles.host;
in
{
  config = lib.mkMerge [
    (lib.mkIf cfg.vm.enable {
      services.qemuGuest.enable = true;
      services.spice-vdagentd.enable = true; # clipboard + resize under virt-manager
      services.fwupd.enable = lib.mkForce false; # no firmware to update in a VM
      # a serial console too (virsh console, headless QEMU)
      boot.kernelParams = [
        "console=tty0"
        "console=ttyS0,115200"
      ];
    })

    {
      virtualisation.vmVariantWithDisko = {
        virtualisation = {
          memorySize = 8192;
          cores = 4;
        };
        # qcow2 (only used space is stored); disko's 2G default cannot even
        # hold the 4G ESP
        disko.devices.disk.main.imageSize = "32G";
        # no passphrase prompt in a throwaway VM; the layout inside is the same
        dotfiles.host.disk.encrypt = lib.mkForce false;
        # a known login for the throwaway VM only; never set on real installs
        users.users.${cfg.user}.initialPassword = "nixos";
        security.sudo.wheelNeedsPassword = false;
        # qemu-vm replaces services.xserver.videoDrivers (virtio-gpu), so a
        # host's NVIDIA bits have no driver to hang off in the VM
        hardware.nvidia-container-toolkit.enable = lib.mkForce false;
      };
    }
  ];
}
