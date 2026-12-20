# Graphical applications from nixpkgs. NixOS only: on a generic distro a
# nix-built GL app needs the nixGL shim to find the host's drivers, which is
# not what home-manager is for — the distro supplies GUI apps there instead.
#
# What gets installed follows the other profiles: dev apps with
# profiles.dev, personal apps with profiles.personal. System-integrated
# programs (Steam, virt-manager, KDE Connect, Docker, flatpak, ...) are NixOS
# modules instead — see nixos/modules/.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  p = config.dotfiles.profiles;
in
{
  config = lib.mkIf p.gui.enable {
    assertions = [
      {
        assertion = config.lib.dotfiles.nixos;
        message = ''
          dotfiles.profiles.gui needs dotfiles.platform = "nixos". On other
          distros install GUI apps from the distro (nix-built GL apps cannot
          find the host's GPU drivers without nixGL).
        '';
      }
    ];

    # OBS with the NDI plugin
    programs.obs-studio = lib.mkIf p.personal.enable {
      enable = true;
      plugins = [ pkgs.obs-studio-plugins.distroav ];
    };

    # System-integrated apps (Steam, virt-manager, KDE Connect, ...) are NixOS
    # modules instead; see nixos/modules/.
    home.packages =
      with pkgs;
      [
        # everyday (chromium: desktop/browser.nix, wrapped with the flags file)
        ghostty
        haruna
        libreoffice-qt
        kdePackages.krdc
        rustdesk-flutter
      ]
      ++ lib.optionals p.dev.enable [
        zed-editor
        obsidian
        slack
        appflowy
      ]
      ++ lib.optionals p.personal.enable [
        calibre
        element-desktop
        syncplay
        blender
        gnome-chess
        streamcontroller
        # discord-canary
        # gpu-screen-recorder
      ];
  };
}
