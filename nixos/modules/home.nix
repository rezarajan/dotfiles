# The user environment: home-manager as a NixOS module, with the same
# profiles the standalone configs use (../../home-manager), plus the parts that
# only work on NixOS (dotfiles.profiles.gui).
{
  config,
  lib,
  inputs,
  ...
}:

let
  cfg = config.dotfiles.host;
in
{
  home-manager = {
    useGlobalPkgs = true; # one nixpkgs (with ../../flake.nix's overlays)
    useUserPackages = true;
    backupFileExtension = "hm-backup";

    users.${cfg.user} = {
      imports = [
        ../../home-manager
        inputs.plasma-manager.homeModules.plasma-manager
      ];

      dotfiles = {
        platform = "nixos";
        profiles = {
          dev.enable = cfg.profiles.dev.enable;
          personal.enable = cfg.profiles.personal.enable;
          desktop.enable = true;
          gui.enable = true;
        };
        hyprland = {
          inherit (cfg.hyprland) enable;
          packages = cfg.hyprland.enable;
        };
      };
    };
  };
}
