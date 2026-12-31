# The same user on a laptop: ./cascadura.nix, tuned for running on battery.
{
  imports = [ ./cascadura.nix ];

  dotfiles.ghostty.cursorAnimation = false;
}
