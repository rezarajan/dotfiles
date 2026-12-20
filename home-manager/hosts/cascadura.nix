# This CachyOS machine, standalone home-manager. Everything it had before the
# profile split, nothing more: the distro owns the desktop session and the GUI
# apps (pacman), nix the dev toolchain, CLI tools and every config/theme.
{ pkgs, ... }:

{
  dotfiles.profiles = {
    dev.enable = true;
    desktop.enable = true;
    personal.enable = true;
  };

  dotfiles.hyprland.enable = false;
  dotfiles.hyprland.packages = false;

  # Kept from before the split. Strictly a GUI app (it belongs to the distro
  # here), but it only drives mpv and needs no GL of its own, so it runs fine
  # from nix; move it to pacman whenever convenient.
  home.packages = [ pkgs.syncplay ];
}
