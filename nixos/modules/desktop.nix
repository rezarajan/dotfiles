# The desktop every host gets: KDE Plasma 6 on Wayland behind Plasma Login
# Manager, PipeWire, Bluetooth, flatpak.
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
  environment.plasma6.excludePackages = [ pkgs.kdePackages.kate ];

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
  # monitor brightness over DDC/CI, for the bar's Display tab
  hardware.i2c.enable = true;
  users.users.${cfg.user}.extraGroups = [ "i2c" ];
  programs.kdeconnect.enable = true;
  services.gvfs.enable = true; # gvfs + gvfs-smb
  services.usbmuxd.enable = true; # iPhones, with ifuse
  # loadable on demand (OBS virtual camera)
  boot.extraModulePackages = [ config.boot.kernelPackages.v4l2loopback ];

  # ── Mounting ────────────────────────────────────────────────────────────
  # ISOs: `udisksctl loop-setup -f image.iso` (udisks2 comes with Plasma),
  # then Dolphin mounts it like any drive. FUSE (sshfs) is on by default.
  # AppImages run directly through binfmt:
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  # ── Apps that integrate with the system ────────────────────────────────
  # Apps come from nixpkgs; flatpak and AppImage are only for what nixpkgs
  # does not package.
  services.flatpak.enable = true;

  environment.systemPackages = with pkgs; [
    # The Qt plugin stack comes from the system profile on NixOS, so the
    # Kvantum style the look-and-feel packages select must be installed here.
    kdePackages.qtstyleplugin-kvantum
    btrfs-assistant # snapper GUI
    libheif # HEIC thumbnails/viewing
    ifuse
    # Plasma add-ons
    kurve # luisbocanegra.audio.visualizer panel widget
    (callPackage ../pkgs/better-blur-dx.nix { })
    (callPackage ../pkgs/smart-video-wallpaper-reborn.nix { })
    (callPackage ../pkgs/window-title-reborn.nix { }) # the panel's window title (home-manager/desktop/plasma.nix)
    # gsettings for the portal sync unit (home-manager/desktop/kde.nix)
    glib
    wl-clipboard
    xsettingsd
  ];

  # Inter and JetBrains Mono are the UI fonts home-manager sets; here too for
  # system-level apps like the login screen.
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
