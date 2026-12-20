# The knobs a host sets. Variants (../hosts) are just combinations of these:
#
#   dev          profiles.dev                       a VM-friendly dev workstation
#   personal     profiles.personal                  gaming + personal, no dev stack
#   workstation  profiles.dev + profiles.personal   this machine (was CachyOS)
{ config, lib, ... }:

let
  cfg = config.dotfiles.host;
in
{
  options.dotfiles.host = {
    user = lib.mkOption {
      type = lib.types.str;
      default = "cascadura";
      description = "The (single) interactive user.";
    };

    profiles = {
      dev.enable = lib.mkEnableOption ''
        development: containers, VMs, toolchains (and the home-manager dev
        profile + dev GUI apps)'';
      personal.enable = lib.mkEnableOption ''
        personal use: gaming, media, CachyOS-style tuning (and the
        home-manager personal profile + personal GUI apps)'';
    };

    gaming.enable = lib.mkOption {
      type = lib.types.bool;
      default = cfg.profiles.personal.enable;
      defaultText = lib.literalExpression "config.dotfiles.host.profiles.personal.enable";
      description = "Steam + Proton, gamescope, gamemode, MangoHud, Lutris, Heroic.";
    };

    cachyos.enable = lib.mkOption {
      type = lib.types.bool;
      default = cfg.profiles.personal.enable;
      defaultText = lib.literalExpression "config.dotfiles.host.profiles.personal.enable";
      description = ''
        CachyOS-like system tuning: the CachyOS kernel, a sched-ext
        scheduler via scx_loader, ananicy-cpp with the CachyOS rules, and
        CachyOS' sysctl/zram defaults.
      '';
    };

    hyprland.enable = lib.mkEnableOption "the Hyprland session (beside Plasma)";

    nvidia.enable = lib.mkEnableOption "the NVIDIA open kernel driver";

    vm.enable = lib.mkEnableOption ''
      VM guest tuning (qemu/spice guest agents, no firmware updates); also
      what `nix run .#dev-vm` boots'';
  };
}
