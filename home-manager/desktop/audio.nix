# PipeWire virtual devices (../../pipewire/pipewire.conf.d): a null sink plus
# a virtual source, for routing app audio into a call or a recorder. Opt-in —
# they show up as real devices in every mixer once deployed.
{ config, lib, ... }:

let
  inherit (config.lib.dotfiles) link;
in
{
  options.dotfiles.pipewire.virtualDevices.enable =
    lib.mkEnableOption "the PipeWire virtual sink/source pair";

  config =
    lib.mkIf (config.dotfiles.profiles.desktop.enable && config.dotfiles.pipewire.virtualDevices.enable)
      {
        xdg.configFile = {
          "pipewire/pipewire.conf.d/10-null-sink.conf".source =
            link "pipewire/pipewire.conf.d/10-null-sink.conf";
          "pipewire/pipewire.conf.d/20-link-null-sink.conf".source =
            link "pipewire/pipewire.conf.d/20-link-null-sink.conf";
        };
      };
}
