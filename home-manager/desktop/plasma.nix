# KDE Plasma behaviour, declared (plasma-manager): the keybindings, KWin
# settings and panel of the CachyOS desktop, so every machine gets the same.
# Only what differs from Plasma's defaults is listed; plasma-manager writes
# just these keys at activation and leaves everything else to Plasma.
# The look (themes, colours) is ./kde.nix.
{ config, lib, ... }:

lib.mkIf config.dotfiles.profiles.desktop.enable {
  programs.plasma = {
    enable = true;

    shortcuts = {
      # vim-style window focus and tiling; Meta+arrows no longer tile
      kwin = {
        "Switch Window Left" = "Meta+H";
        "Switch Window Down" = "Meta+J";
        "Switch Window Up" = "Meta+K";
        "Switch Window Right" = "Meta+L";
        "Window Custom Quick Tile Left" = "Meta+Shift+H";
        "Window Custom Quick Tile Bottom" = "Meta+Shift+J";
        "Window Custom Quick Tile Top" = "Meta+Shift+K";
        "Window Custom Quick Tile Right" = "Meta+Shift+L";
        "Window Quick Tile Left" = [ ];
        "Window Quick Tile Bottom" = [ ];
        "Window Quick Tile Top" = [ ];
        "Window Quick Tile Right" = [ ];
        "Switch to Desktop 1" = "Meta+1";
        "Switch to Desktop 2" = "Meta+2";
        "Switch to Desktop 3" = "Meta+3";
        "Switch to Desktop 4" = "Meta+4";
        "Walk Through Windows" = "Alt+Tab";
        "Walk Through Windows (Reverse)" = "Alt+Shift+Tab";
        "Window Close" = [
          "Alt+F4"
          "Meta+Q"
        ];
        "Window Fullscreen" = "Meta+F";
      };
      ksmserver."Lock Session" = "Meta+Ctrl+L"; # Meta+L is focus-right
      org_kde_powerdevil.powerProfile = "Battery"; # Meta+B is the browser
      plasmashell = {
        "activate task manager entry 1" = [ ]; # Meta+1..4 are desktops
        "activate task manager entry 2" = [ ];
        "activate task manager entry 3" = [ ];
        "activate task manager entry 4" = [ ];
        "manage activities" = [ ]; # Meta+Q closes windows
        "next activity" = "Meta+A";
        "previous activity" = "Meta+Shift+A";
      };
      "services/com.mitchellh.ghostty.desktop"._launch = [
        "Ctrl+Alt+T"
        "Meta+Return"
      ];
      "services/chromium.desktop" = {
        _launch = "Meta+B";
        new-private-window = "Meta+Shift+B";
      };
      "services/thorium-browser.desktop" = {
        new-window = "Meta+B";
        new-private-window = "Meta+Shift+B";
      };
      "services/io.github.lgse.Strata.desktop"._launch = "Meta+E";
      "services/org.kde.dolphin.desktop"._launch = [ ];
      "services/org.kde.konsole.desktop"._launch = [ ];
    };

    configFile.kwinrc = {
      "Effect-overview".BorderActivate = 9; # no hot corner
      Plugins = {
        screenedgeEnabled = false;
        slideEnabled = false;
        translucencyEnabled = true;
        zoomEnabled = false;
      };
      "Effect-fadedesktop".AnimationDuration = 225;
      Desktops = {
        Number = 3;
        Rows = 1;
      };
      "Round-Corners" = {
        Size = 12;
        InactiveCornerRadius = 12;
        DisableRoundTile = false;
        Exclusions = "thorium-browser";
        OutlineThickness = 0;
        SecondOutlineThickness = 0;
        InactiveOutlineThickness = 0;
        InactiveSecondOutlineThickness = 0;
      };
    };

    # ./quickshell.nix replaces this panel unless dotfiles.kde.bar says plasma
    panels = lib.mkIf (config.dotfiles.kde.bar == "plasma") [
      {
        location = "top";
        height = 33;
        floating = false;
        opacity = "translucent";
        lengthMode = "fill";
        alignment = "center";
        widgets = [
          "org.kde.plasma.pager"
          {
            name = "org.kde.plasma.windowtitlereborn"; # nixos/pkgs/window-title-reborn.nix
            config.Appearance = {
              fixedLength = 505;
              hideWhenUnavailable = true;
              lengthKind = 2;
            };
          }
          "org.kde.plasma.appmenu"
          "org.kde.plasma.panelspacer"
          "org.kde.plasma.marginsseparator"
          {
            name = "org.kde.plasma.digitalclock";
            config.Appearance = {
              use24hFormat = 2;
              showSeconds = "Always";
              showDate = false;
              dateFormat = "isoDate";
              enabledCalendarPlugins = "alternatecalendar";
            };
          }
          "org.kde.plasma.marginsseparator"
          "org.kde.plasma.panelspacer"
          "org.kde.plasma.marginsseparator"
          {
            name = "luisbocanegra.audio.visualizer"; # kurve
            config.General = {
              visualizerStyle = 0;
              monstercat = true;
              roundedBars = true;
              fillWave = false;
              framerate = 120;
              length = 250;
              noiseReduction = 55;
              disableLeftClick = true;
              hideToolTip = true;
            };
          }
          {
            name = "org.kde.plasma.systemmonitor.memory";
            config = {
              CurrentPreset = "org.kde.plasma.systemmonitor";
              Appearance = {
                chartFace = "org.kde.ksysguard.facegrid";
                title = "Memory Usage";
              };
              "FaceGrid/Appearance" = {
                chartFace = "org.kde.ksysguard.linechart";
                showTitle = false;
              };
              Sensors = {
                highPrioritySensorIds = ''["memory/physical/used"]'';
                lowPrioritySensorIds = ''["memory/physical/total"]'';
                totalSensors = ''["memory/physical/usedPercent"]'';
              };
              SensorColors."memory/physical/used" = "61,174,233";
            };
          }
          "org.kde.plasma.marginsseparator"
          {
            name = "org.kde.plasma.systemtray";
            config.General.extraItems = [
              "org.kde.kdeconnect"
              "org.kde.plasma.bluetooth"
              "org.kde.plasma.cameraindicator"
              "org.kde.plasma.clipboard"
              "org.kde.plasma.devicenotifier"
              "org.kde.plasma.notifications"
              "org.kde.plasma.keyboardindicator"
              "org.kde.kscreen"
              "org.kde.plasma.battery"
              "org.kde.plasma.brightness"
              "org.kde.plasma.keyboardlayout"
              "org.kde.plasma.networkmanagement"
              "org.kde.plasma.volume"
              "org.kde.plasma.mediacontroller"
              "org.kde.plasma.dwellclicker"
            ];
          }
        ];
      }
    ];
  };
}
