# NVIDIA with the open kernel module (RTX 20xx and newer), as on the CachyOS
# install (nvidia-open). Wayland needs modesetting; 32-bit GL for Steam.
{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf config.dotfiles.host.nvidia.enable {
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = [ pkgs.nvidia-vaapi-driver ]; # libva-nvidia-driver
  };
  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    nvidiaSettings = true;
    # the newest driver branch built for the running kernel
    package = config.boot.kernelPackages.nvidiaPackages.latest;
  };
  # from CachyOS' /usr/lib/modprobe.d/nvidia.conf
  boot.extraModprobeConfig = ''
    options nvidia NVreg_InitializeSystemMemoryAllocations=0
  '';
  boot.blacklistedKernelModules = [
    "nouveau"
    "nova_core"
    "nova_drm"
  ];
}
