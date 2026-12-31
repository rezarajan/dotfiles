# Ghostty: its config (../../ghostty), and the few things that differ by machine.
{ config, lib, ... }:

let
  cfg = config.dotfiles;
  inherit (config.lib.dotfiles) link;
in
{
  options.dotfiles.ghostty.cursorAnimation = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = ''
      The Zed-style gliding cursor (ghostty/shaders/cursor-warp.glsl). A custom
      shader makes Ghostty redraw continuously while focused, moving or not,
      which keeps a laptop's integrated GPU busy: turn it off on battery
      powered machines.
    '';
  };

  config = lib.mkIf cfg.profiles.desktop.enable {
    xdg.configFile = {
      # out-of-store: ghostty reloads its config live
      "ghostty".source = link "ghostty";

      # read after ghostty/config, which includes it if it exists
      "ghostty-host/config" = lib.mkIf (!cfg.ghostty.cursorAnimation) {
        text = ''
          # dotfiles.ghostty.cursorAnimation = false
          custom-shader =
        '';
      };
    };
  };
}
