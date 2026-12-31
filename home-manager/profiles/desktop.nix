# Desktop configuration: theming for KDE Plasma and Hyprland, fonts, and the
# configs of desktop apps. Config only — no graphical packages (those are
# ./gui.nix, NixOS only), so it applies to a distro-provided desktop as well.
{ ... }:

{
  imports = [
    ../desktop/kde.nix
    ../desktop/plasma.nix
    ../desktop/quickshell.nix
    ../desktop/hyprland.nix
    ../desktop/browser.nix
    ../desktop/fonts.nix
    ../desktop/audio.nix
    ../desktop/ghostty.nix
    ../dotfiles/zed
  ];
}
