# The Quickshell bar (../../quickshell), in place of the Plasma top panel:
# floating acrylic pills, media and control popups, and the notification
# server the panel used to host.
#
# Colours come from quickshell/themes/, generated with every other artifact;
# the bar follows kdeglobals' ColorScheme live, so nothing here or in the
# light/dark toggle has to know about it.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.dotfiles;
  inherit (config.lib.dotfiles) hostBin link nixos;

  # KWin only shows the window list (and with it each window's global menu) to
  # a client whose .desktop file asks, matched by the executable's real path
  executable =
    if nixos then "${pkgs.quickshell}/bin/.quickshell-wrapped" else "/usr/bin/quickshell";

  # scripts/appmenu.py needs dbus and gi; on a generic distro that is the
  # distro's python, since a bare nix python3 carries neither
  python =
    if nixos then
      "${
        pkgs.python3.withPackages (p: [
          p.dbus-python
          p.pygobject3
        ])
      }/bin/python3"
    else
      hostBin "python3";

  quickshell = if nixos then lib.getExe pkgs.quickshell else hostBin "quickshell";
in
{
  options.dotfiles.kde.bar = lib.mkOption {
    type = lib.types.enum [
      "quickshell"
      "plasma"
    ];
    default = "quickshell";
    description = ''
      The top bar of the Plasma session. "plasma" declares the KDE panel
      (./plasma.nix); "quickshell" runs the bar in ../../quickshell. A panel
      that already exists is not removed either way: remove it once in Plasma's
      edit mode. On a generic distro install `quickshell` and `cava` with the
      distro's package manager, plus `ddcutil` for monitor brightness.
    '';
  };

  config = lib.mkIf (cfg.profiles.desktop.enable && cfg.kde.bar == "quickshell") {
    home.packages = lib.optionals nixos [
      pkgs.quickshell
      pkgs.cava
      pkgs.ddcutil # external monitor brightness; needs hardware.i2c.enable
      pkgs.nerd-fonts.symbols-only
    ];

    xdg.configFile."quickshell/acrylic".source = link "quickshell";

    xdg.dataFile."applications/org.quickshell.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Quickshell
      NoDisplay=true
      Exec=${executable}
      X-KDE-Wayland-Interfaces=org_kde_plasma_window_management
    '';

    # store symlinks all carry the same mtime, so KDE's cache misses changes.
    # With the session's program dirs: activation's PATH has none, and a cache
    # built that way drops apps with a TryExec (ghostty, and its shortcuts)
    home.activation.quickshellSycoca = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      [ ! -x ${hostBin "kbuildsycoca6"} ] || PATH="$HOME/.local/bin:$HOME/.nix-profile/bin:${dirOf (hostBin "kbuildsycoca6")}:$PATH" \
        run timeout 30 ${hostBin "kbuildsycoca6"} >/dev/null 2>&1 || true
    '';

    systemd.user.services.acrylic-bar = {
      Unit = {
        Description = "Quickshell bar";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
        # Hyprland has waybar
        ConditionEnvironment = "XDG_CURRENT_DESKTOP=KDE";
      };
      Service = {
        ExecStart = "${quickshell} -c acrylic";
        Environment = [
          "ACRYLIC_PYTHON=${python}"
          "QT_QPA_PLATFORMTHEME=kde"
        ];
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
