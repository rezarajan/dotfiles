{ config, lib, ... }:

# Browser launch flags — session-independent, so this is deliberately not
# part of the Hyprland or KDE module.
#
# The flags files are an Arch convention: /usr/bin/chromium is a small
# launcher that prepends ~/.config/chromium-flags.conf to the real
# binary's argv (blank lines and # comments stripped); Arch's electron
# wrappers do the same with electron-flags.conf.
#
# The load-bearing flag is --password-store. Chromium derives its
# cookie/password encryption key from whatever desktop it detects: KDE
# gets KWallet, an unrecognised desktop gets `basic` — a hardcoded key.
# XDG_CURRENT_DESKTOP=Hyprland is unrecognised, so the Hyprland session
# could not decrypt anything the KDE session had written and silently
# discarded it, one profile at a time. Pinning the store keeps both
# sessions on the same wallet. Its companion is the Secret portal
# override in xdg-desktop-portal/hyprland-portals.conf (linked by
# ./hyprland.nix) — Chromium reaches the wallet by either route and both
# now behave identically in both sessions.

#
# nixpkgs' chromium has no such launcher, so on NixOS the same file is baked
# into the package's wrapper instead (needs a switch to change there).

let
  inherit (config.lib.dotfiles) link nixos;
  # the flags file's own syntax: one flag per line, blank lines and # comments
  flags = lib.filter (l: l != "" && !lib.hasPrefix "#" l) (
    map lib.trim (lib.splitString "\n" (builtins.readFile ../../chromium-flags.conf))
  );
in
lib.mkIf config.dotfiles.profiles.desktop.enable {
  # out-of-store so a flag edit takes effect on the next browser launch,
  # with no home-manager switch
  xdg.configFile = {
    "chromium-flags.conf".source = link "chromium-flags.conf";
    "electron-flags.conf".source = link "electron-flags.conf";
  };

  programs.chromium = lib.mkIf (nixos && config.dotfiles.profiles.gui.enable) {
    enable = true;
    commandLineArgs = flags;
  };
}
