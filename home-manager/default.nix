# Entry point for the user environment, on NixOS (nixos/modules/home.nix) and
# standalone on any other Linux (flake.nix homeConfigurations).
#
# Everything is opt-in per profile:
#
#   dotfiles.profiles.dev       CLI dev toolchain, shell, editor. Portable:
#                               the only thing a non-NixOS box needs.
#   dotfiles.profiles.desktop   desktop configuration + theming (KDE, Hyprland,
#                               fonts, terminal greeting, app configs). Config
#                               only; works against a distro desktop too.
#   dotfiles.profiles.personal  personal CLI tools.
#   dotfiles.profiles.gui       graphical apps from nixpkgs. NixOS only: on
#                               other distros GUI apps come from the distro
#                               (nix-built GL apps need nixGL there, which
#                               this repo deliberately no longer uses).
{ lib, ... }:

{
  imports = [
    ./home.nix
    ./platform.nix
    ./shell # always on: fish, fastfetch greeting, zoxide, neovim + its config
    ./profiles/dev.nix
    ./profiles/desktop.nix
    ./profiles/personal.nix
    ./profiles/gui.nix
  ];

  options.dotfiles.profiles = {
    dev.enable = lib.mkEnableOption "the portable development profile";
    desktop.enable = lib.mkEnableOption "desktop configuration and theming";
    personal.enable = lib.mkEnableOption "personal CLI tools";
    gui.enable = lib.mkEnableOption "graphical applications from nixpkgs (NixOS only)";
  };
}
