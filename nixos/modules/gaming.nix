# Gaming, CachyOS-style: Steam with Proton-GE beside Valve's Proton, the
# gamescope session, gamemode, MangoHud, and the other launchers — what
# cachyos-gaming-meta + cachyos-gaming-applications installed.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.dotfiles.host;
in
lib.mkIf cfg.profiles.personal.enable {
  programs.steam = {
    enable = true;
    # Proton-GE shows up in Steam's compatibility-tool list next to Valve's
    # (CachyOS ships proton-cachyos for the same role).
    extraCompatPackages = [ pkgs.proton-ge-bin ];
    gamescopeSession.enable = true;
    protontricks.enable = true;
    remotePlay.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
  };
  hardware.steam-hardware.enable = true; # controller udev rules (steam-devices)
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  programs.gamescope = {
    enable = true;
    capSysNice = true;
  };
  programs.gamemode.enable = true;
  users.users.${cfg.user}.extraGroups = [ "gamemode" ];

  environment.systemPackages = with pkgs; [
    mangohud
    goverlay # MangoHud configurator
    steamcmd
    faugus-launcher
    umu-launcher
    vulkan-tools
    lutris
    heroic
    protonup-qt
    wineWow64Packages.stagingFull
    winetricks
  ];
}
