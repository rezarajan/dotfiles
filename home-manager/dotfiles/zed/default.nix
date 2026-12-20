{ config, lib, ... }:

lib.mkIf config.dotfiles.profiles.desktop.enable {
  # settings.json is deliberately unmanaged: zed rewrites it from its UI.
  home.file.".config/zed/keymap.json" = {
    source = ./keymap.json;
    force = true;
  };
}
