# Desktop/gaming responsiveness tuning for personal-use hosts: a sched-ext
# scheduler, ananicy-cpp, and VM/kernel sysctls. Works with any kernel
# >= 6.12 (sched-ext); the kernel itself is chosen per host (./kernels.nix).
{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf config.dotfiles.host.profiles.personal.enable {
  # Switch live with `scxctl switch -s <scheduler>`.
  services.scx-loader = {
    enable = true;
    config.default_sched = "scx_lavd";
  };

  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
  };

  # swappiness 150 suits zram swap (./base.nix)
  boot.kernel.sysctl = {
    "vm.swappiness" = 150;
    "vm.vfs_cache_pressure" = 50;
    "vm.dirty_ratio" = 10;
    "vm.dirty_background_ratio" = 3;
    "vm.page-cluster" = 0;
    "vm.max_map_count" = 1048576; # games (and Steam's own default)
    "kernel.nmi_watchdog" = 0;
    "kernel.unprivileged_userns_clone" = 1;
    "kernel.printk" = "3 3 3 3";
    "kernel.kptr_restrict" = 2;
    "kernel.sysrq" = 1;
    "kernel.split_lock_mitigate" = 0;
    "net.core.netdev_max_backlog" = 4096;
    "fs.file-max" = 2097152;
  };
}
