# What an environment (../hosts) is made of. Hardware is never set here: it is
# detected on each machine (./hardware.nix).
#
#   dev          profiles.dev                       development, GUI apps included
#   personal     profiles.personal                  gaming + personal, no dev stack
#   workstation  profiles.dev + profiles.personal   both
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
        personal use: gaming, media, responsiveness tuning (and the
        home-manager personal profile + personal GUI apps)'';
    };

    hyprland.enable = lib.mkEnableOption "the Hyprland session (beside Plasma)";

  };
}
