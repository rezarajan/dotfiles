{ config, lib, ... }:

lib.mkIf config.dotfiles.profiles.desktop.enable {
  # settings.json is deliberately unmanaged: zed rewrites it from its UI. A
  # machine without one is seeded with the copy here; refresh that copy with
  # `cp ~/.config/zed/settings.json` after changing settings worth keeping.
  home.activation.zedSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -e "${config.xdg.configHome}/zed/settings.json" ]; then
      run install -Dm644 ${./settings.json} "${config.xdg.configHome}/zed/settings.json"
    fi
  '';

  home.file.".config/zed/keymap.json" = {
    source = ./keymap.json;
    force = true;
  };
}
