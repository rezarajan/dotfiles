{
  config,
  pkgs,
  lib,
  ...
}:

# Hyprland session (Lua config, Hyprland >= 0.55) — companion to the KDE
# module. The configs themselves live at the repo top level (hypr/, waybar/,
# rofi/, swaync/, wlogout/) and are linked out-of-store so edits apply
# without a home-manager switch; Hyprland hot-reloads on save.
#
# Hyprland itself comes from the system: on NixOS `programs.hyprland` (see
# nixos/modules/desktop.nix), on Arch `pacman -S hyprland`. With
# `dotfiles.hyprland.packages` the companions (bar, launcher, tools) come from
# nixpkgs: all of them on NixOS, only the CLI ones elsewhere — a nix-built GUI
# or GL program cannot find a non-NixOS host's GPU drivers, so on Arch those
# come from pacman (waybar swaync rofi wlogout awww hyprpaper swaybg hypridle
# swappy wdisplays pwvucontrol pavucontrol network-manager-applet blueman).

let
  cfg = config.dotfiles.hyprland;
  inherit (config.lib.dotfiles) link nixos;
in
{
  options.dotfiles.hyprland = {
    enable = lib.mkEnableOption "Hyprland session configs (Lua)";
    packages = lib.mkEnableOption "companion packages from nixpkgs";
  };

  config = lib.mkIf (cfg.enable && config.dotfiles.profiles.desktop.enable) {
    xdg.configFile = {
      "hypr".source = link "hypr";
      "waybar".source = link "waybar";
      "rofi".source = link "rofi";
      "swaync".source = link "swaync";
      "wlogout".source = link "wlogout";
      "xdg-desktop-portal/hyprland-portals.conf".source = link "xdg-desktop-portal/hyprland-portals.conf";
    };

    home.packages = lib.mkIf cfg.packages (
      # GUI / GL programs: NixOS only (hyprpaper and awww hard-require
      # working GL; GTK4 apps like swaync use the GL renderer too)
      (lib.optionals nixos (
        with pkgs;
        [
          waybar
          swaynotificationcenter
          rofi # rofi-wayland was merged into rofi upstream
          wlogout
          awww # animated wallpaper transitions (scripts/wallpaper.sh)
          hyprpaper
          swaybg # wallpaper fallback where hyprpaper's GL init fails (VMs)
          hypridle
          # NOTE: hyprlock and swaylock are never installed here. On NixOS
          # they are system programs (programs.hyprlock + a PAM service, see
          # nixos/modules/desktop.nix). On other distros they must come from the
          # distro: a nix-built lock screen cannot authenticate on a non-NixOS
          # host — it links nixpkgs' libpam (module dir = the nix store, not
          # /usr/lib/security) and nixpkgs' unix_chkpwd is not setuid root, so
          # pam_unix never reads /etc/shadow. The distro packages also ship the
          # /etc/pam.d/ service files, which nix cannot install. Installing
          # them here rejects the correct password and strands the session.
          #   Arch: pacman -S hyprlock swaylock
          swappy
          # monitor arrangement GUI. NOT nwg-displays: that one applies its
          # changes with `hyprctl keyword monitor`, which the Lua config
          # parser rejects outright ("keyword can't work with non-legacy
          # parsers"). wdisplays drives zwlr_output_manager_v1 instead, so
          # it works — scripts/monitors.sh persists the result afterwards.
          wdisplays
          pwvucontrol # audio mixer, shown as a bar dropdown applet
          pavucontrol # fallback mixer
          networkmanagerapplet # nm-connection-editor + tray applet
          blueman
          # NOTE: no qt6ct from nixpkgs — its style plugin lands in this
          # profile's qt-6/plugins/styles and would be found before the
          # distro's. Take a fallback theme from the distro (pacman -S qt6ct).
        ]
      ))
      ++ (with pkgs; [
        # CLI tools — no GL, no wrapping needed
        imagemagick # composes the swaylock wallpaper/clock lock image
        # NOTE: this env carries the PyGObject bindings but none of the
        # GTK typelibs, so gi.require_version("Gtk", "3.0") fails inside
        # it — and it shadows the distro python in PATH. scripts/panel.sh
        # probes for an interpreter that can actually reach GTK rather
        # than trusting `python3`; on non-NixOS that lands on the
        # distro's python-gobject.
        (python3.withPackages (p: [ p.pygobject3 ])) # media/calendar/displays applets
        grim
        slurp
        wf-recorder
        cliphist
        wl-clipboard
        brightnessctl
        playerctl
        libnotify
        jq
        psmisc # fuser, for the camera-in-use indicator
        # NOTE: plasma-integration deliberately NOT from nixpkgs — see the
        # note in kde-gruvbox.nix. The distro package provides the same
        # "kde" platform theme built against the distro's Qt, so KDE apps
        # still read kdeglobals under Hyprland without the ABI mismatch
        # that makes a Plasma login segfault.
      ])
    );
  };
}
