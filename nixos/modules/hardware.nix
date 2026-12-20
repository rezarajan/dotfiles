# The machine: everything about it lives on the machine itself, in
# /etc/nixos/, never in this repo, so the same environment runs anywhere:
#
#   facter.json                  its hardware (nixos-facter): microcode, kernel
#                                modules, firmware, AMD/Intel graphics through
#                                NixOS' hardware.facter; the NVIDIA driver and VM
#                                guest agents below (facter leaves those out on
#                                purpose); the kernel's CPU target (./kernels.nix)
#   hostname                     its name
#   hardware-configuration.nix   only on a NixOS that adopted an environment
#                                without a reinstall: it keeps its own disks
#
# Reading /etc needs --impure (`dotfiles` passes it). While installing, the
# files are under DOTFILES_ROOT (/mnt). Pure evaluation (nix flake check) has
# no machine and none of this.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  root = builtins.getEnv "DOTFILES_ROOT";
  local =
    file:
    let
      path = "${root}/etc/nixos/${file}";
    in
    if !lib.inPureEvalMode && builtins.pathExists path then path else null;
  report = local "facter.json";
  hostname = local "hostname";
  adopted = local "hardware-configuration.nix";

  facter = config.hardware.facter;
  nvidia = builtins.any (g: (g.vendor.value or 0) == 4318) (
    facter.report.hardware.graphics_card or [ ]
  ); # 0x10de
  guest = report != null && !facter.detected.virtualisation.none.enable;
  qemu = report != null && facter.detected.virtualisation.qemu.enable;
in
{
  imports = lib.optional (adopted != null) adopted;

  # this repo's disk layout (./disk.nix), unless the machine kept its own
  options.dotfiles.host.disk.managed = lib.mkOption {
    type = lib.types.bool;
    default = adopted == null;
    readOnly = true;
    internal = true;
  };

  config = lib.mkMerge [
    {
      hardware.facter.reportPath = report;
      networking.hostName = lib.mkIf (hostname != null) (lib.trim (builtins.readFile hostname));
    }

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
