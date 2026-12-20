# CachyOS-like system tuning: what makes the CachyOS install feel like
# CachyOS, minus the distro.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

let
  cfg = config.dotfiles.host;
in
{
  options.dotfiles.host.cachyos.kernel = lib.mkOption {
    type = lib.types.str;
    default = "latest";
    example = "latest-zen4";
    description = ''
      Which CachyOS kernel: the suffix of a `linuxPackages-cachyos-*` set in
      nix-cachyos-kernel (latest, latest-x86_64-v3, latest-zen4, lts, bore,
      ...). Match the CPU: CachyOS itself picks v3/v4/zen4 by CPU.
    '';
  };

  config = lib.mkIf cfg.cachyos.enable {
    # The CachyOS kernel (BORE + CachyOS patches/tunings), from
    # github:xddxdd/nix-cachyos-kernel. The `pinned` overlay builds against that
    # flake's own nixpkgs, which is what its Hydra cached.
    nixpkgs.overlays = [ inputs.nix-cachyos-kernel.overlays.pinned ];
    boot.kernelPackages = pkgs.cachyosKernels."linuxPackages-cachyos-${cfg.cachyos.kernel}";
    nix.settings = {
      extra-substituters = [ "https://cache.lantian.pub/lantian" ];
      extra-trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
    };

    # sched-ext schedulers through scx_loader (CachyOS' scx-manager front-end
    # talks to the same daemon). LAVD is the latency-oriented one CachyOS
    # recommends for gaming; switch live with `scxctl switch -s <sched>`.
    services.scx-loader = {
      enable = true;
      config.default_sched = "scx_lavd";
    };

    # ananicy-cpp with the CachyOS rule set (process nice/ionice/cgroup rules)
    services.ananicy = {
      enable = true;
      package = pkgs.ananicy-cpp;
      rulesProvider = pkgs.ananicy-rules-cachyos;
    };

    # /usr/lib/sysctl.d/70-cachyos-settings.conf, as running on the CachyOS
    # install (swappiness is the effective 150, tuned for zram swap).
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
  };
}
