# The machine's hardware, detected and never configured: nixos-facter's report
# (nixos/machines/<hostname>/facter.json in the machine's own clone) drives
# microcode, kernel modules, firmware and AMD/Intel graphics through NixOS'
# hardware.facter. Below: what facter leaves out on purpose (the NVIDIA driver,
# VM guest agents); the kernel's CPU target follows the same report
# (./kernels.nix). An environment evaluated without a machine has none of it.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  facter = config.hardware.facter;
  nvidia = builtins.any (g: (g.vendor.value or 0) == 4318) (
    facter.report.hardware.graphics_card or [ ]
  ); # 0x10de
  probed = facter.reportPath != null;
  guest = probed && !facter.detected.virtualisation.none.enable;
  qemu = probed && facter.detected.virtualisation.qemu.enable;
in
{
  # this repo's disk layout (./disk.nix); a NixOS adopted without a reinstall
  # sets it false in its machine directory and keeps its own disks
  options.dotfiles.host.disk.managed = lib.mkOption {
    type = lib.types.bool;
    default = true;
  };

  config = lib.mkMerge [
    (lib.mkIf nvidia {
      # the open kernel module (RTX 20xx and newer); Wayland needs modesetting
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
        extraPackages = [ pkgs.nvidia-vaapi-driver ];
      };
      hardware.nvidia = {
        open = true;
        modesetting.enable = true;
        nvidiaSettings = true;
        package = config.boot.kernelPackages.nvidiaPackages.latest;
      };
      boot.extraModprobeConfig = "options nvidia NVreg_InitializeSystemMemoryAllocations=0";
      boot.blacklistedKernelModules = [
        "nouveau"
        "nova_core"
        "nova_drm"
      ];
    })

    (lib.mkIf qemu {
      services.qemuGuest.enable = true;
      services.spice-vdagentd.enable = true; # clipboard + resize under virt-manager
    })

    (lib.mkIf guest {
      services.fwupd.enable = lib.mkForce false; # no firmware to update in a VM
      boot.plymouth.enable = false;
      boot.kernelParams = [
        "console=tty0"
        "console=ttyS0,115200" # virsh console, headless QEMU
      ];
    })
  ];
}
