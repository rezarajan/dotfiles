# The desktop every host gets: KDE Plasma 6 on Wayland behind Plasma Login
# Manager (as on the CachyOS install), PipeWire, Bluetooth, printing, flatpak.
# The look (themes, fonts, Kvantum, GTK) is home-manager's: profiles.desktop.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.dotfiles.host;
in
{
  services.desktopManager.plasma6.enable = true;
  services.displayManager.plasma-login-manager.enable = true;
  services.displayManager.defaultSession = "plasma";

  # ── Hyprland (optional second session) ─────────────────────────────────
  programs.hyprland.enable = cfg.hyprland.enable;
  # Lock screens need a PAM service; nixpkgs' builds work on NixOS (on other
  # distros they cannot — see home-manager/desktop/hyprland.nix).
  programs.hyprlock.enable = cfg.hyprland.enable;
  security.pam.services.swaylock = lib.mkIf cfg.hyprland.enable { };

  # ── Audio / devices ─────────────────────────────────────────────────────
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # JACK apps: run them through `pw-jack` (the global jack.enable is deprecated)
  };
  hardware.bluetooth.enable = true;
  services.power-profiles-daemon.enable = true;
  services.printing = {
    enable = true;
    drivers = with pkgs; [
      gutenprint
      foomatic-db-ppds-withNonfreeDb
      cups-pdf-to-pdf
    ];
  };
  programs.kdeconnect.enable = true;

  # ── Apps that integrate with the system ────────────────────────────────
  # Available for ad-hoc apps; the ones CachyOS had as flatpaks are declared
  # from nixpkgs instead (home-manager/profiles/gui.nix).
  services.flatpak.enable = true;
  programs.partition-manager.enable = true;

  environment.systemPackages = with pkgs; [
    # The Qt plugin stack comes from the system profile on NixOS, so the
    # Kvantum style the look-and-feel packages select must be installed here.
    kdePackages.qtstyleplugin-kvantum
    kde-rounded-corners # kwin-effect-rounded-corners on CachyOS
    kdePackages.kcalc
    kdePackages.filelight
    kdePackages.kio-admin
    kdePackages.plasma-browser-integration
    kdePackages.kdialog
    btrfs-assistant # snapper GUI
    # gsettings for the portal sync unit (home-manager/desktop/kde.nix)
    glib
    wl-clipboard
    xsettingsd
  ];

  # Same families the CachyOS install has, plus the UI fonts home-manager
  # sets (Inter, JetBrains Mono) for system-level apps like the login screen.
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    dejavu_fonts
    liberation_ttf
    cantarell-fonts
    open-sans
    nerd-fonts.meslo-lg
    nerd-fonts.fantasque-sans-mono # cachyos-fish-config's font
    inter
    jetbrains-mono
  ];
}
