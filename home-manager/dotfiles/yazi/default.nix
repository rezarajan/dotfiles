{ config, lib, ... }:

lib.mkIf config.dotfiles.profiles.dev.enable {
  home.file.".config/yazi/yazi.toml".source = ./yazi.toml;
}
