# Personal CLI tools. Graphical personal apps are in ./gui.nix.
{
  config,
  lib,
  pkgs,
  ...
}:

{
  config = lib.mkIf config.dotfiles.profiles.personal.enable {
    home.packages =
      with pkgs;
      [
        ani-skip
        imagemagick
        # whipper # cd audio ripper
      ]
      # supplied by pacman on the CachyOS host; nix copies would shadow them
      ++ lib.optionals config.lib.dotfiles.nixos [
        ani-cli
        yt-dlp
      ];
  };
}
