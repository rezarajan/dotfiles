{
  config,
  lib,
  pkgs,
  ...
}:

# Terminal layer: fish config + the animated fastfetch greeting system.
#
# fish_greeting (ghostty-only) runs fastfetch-animated: size-adaptive
# logo selection with live resize handling, a continual color wave over
# ascii logos, ascii frame-flipping, and kitty-graphics png frame
# flipping for the animated Oathkeeper keyblade (master vector art with
# SMIL animation in ./fastfetch/oathkeeper.svg; frames regenerate via
# ./fastfetch/tools/keyblade_gen.py). Active logo selection lives in
# fish universal variables (mutable, not managed here) — switch with:
#   fastfetch-logo --moon                                     # moon phase
#   fastfetch-logo ~/.config/fastfetch/oathkeeper-frames-png  # keyblade
#   fastfetch-logo oathkeeper                                 # figlet text
#   fastfetch-logo --clear                                    # distro logo
#
# NOTE: config.fish is store-managed now, so tools that append to it
# (e.g. `lms bootstrap`) will fail — add such lines here instead.
#
# The shell is the CachyOS fish setup: cachyos-config.fish (aliases, done
# notifications, bang-bang) plus the pure prompt, autopair and fzf bindings,
# which pacman installs system-wide on CachyOS. On NixOS the same upstream
# config is pinned here and the plugins come from nixpkgs, so the shell is
# identical on both.
let
  nixos = config.lib.dotfiles.nixos;
  fromDistro = config.dotfiles.fishFromDistro;

  cachyosFishConfig = pkgs.stdenvNoCC.mkDerivation {
    pname = "cachyos-fish-config";
    version = "16-unstable"; # matches the Arch package cachyos-fish-config 16-1
    src = pkgs.fetchFromGitHub {
      owner = "CachyOS";
      repo = "cachyos-fish-config";
      rev = "cc78c7f7a8a7a623aaaa9283994b64ce4fc50d6a";
      hash = "sha256-DIXlxtb5SwpxGTahAXFYKuhIic1TqvnURYAkYadKX9Q=";
    };
    installPhase = ''
      dir=$out/share/cachyos-fish-config
      mkdir -p $dir
      cp -r cachyos-config.fish conf.d $dir/
      substituteInPlace $dir/cachyos-config.fish \
        --replace-fail /usr/share/cachyos-fish-config $dir
    '';
  };

  cachyosConfig =
    if fromDistro then
      "/usr/share/cachyos-fish-config/cachyos-config.fish"
    else
      "${cachyosFishConfig}/share/cachyos-fish-config/cachyos-config.fish";
in
# Always on, whatever the profiles: every host's user gets the same shell and
# editor (a personal-only NixOS host has no dev profile, and config.fish
# itself needs zoxide).
{
  options.dotfiles.fishFromDistro = lib.mkOption {
    type = lib.types.bool;
    default = !nixos;
    description = ''
      The distro installs cachyos-fish-config and its plugins (CachyOS). Set
      to false on other distros to take them from nixpkgs, as NixOS does.
    '';
  };

  config.programs.zoxide.enable = true;

  # the editor everywhere ($EDITOR, home.nix); out-of-store, so edits apply on
  # the next launch and vim.pack writes nvim-pack-lock.json back into the repo
  config.xdg.configFile."nvim".source = config.lib.dotfiles.link "nvim";

  config.home.packages = [
    pkgs.figlet
    pkgs.neovim
  ]
  # A C toolchain for nvim (treesitter parsers, telescope-fzf-native,
  # LuaSnip's jsregexp) and unzip for mason. On other distros the distro's
  # are used: a nix gcc earlier in PATH would shadow them for everything else.
  ++ lib.optionals nixos (
    with pkgs;
    [
      gcc
      gnumake
      unzip
    ]
  )
  # what pacman's cachyos-fish-config pulls in on CachyOS
  ++ lib.optionals (!fromDistro) (
    with pkgs;
    [
      fishPlugins.pure
      fishPlugins.autopair
      fzf
      bat
      eza
      fastfetch
      tealdeer
    ]
  );

  config.xdg.configFile = {
    "fish/config.fish" = {
      force = true;
      text = ''
        source ${cachyosConfig}
      ''
      + builtins.readFile ./fish/config.fish;
    };

    "fish/functions/fastfetch-animated.fish" = {
      force = true;
      source = ./fish/functions/fastfetch-animated.fish;
    };

    "fish/functions/fastfetch-logo.fish" = {
      force = true;
      source = ./fish/functions/fastfetch-logo.fish;
    };

    "fastfetch/kitty_transmit.py" = {
      force = true;
      source = ./fastfetch/tools/kitty_transmit.py;
    };

    # current-moon-phase renderer; the greeting's `moon` logo mode calls
    # it daily and shows the result via kitty graphics
    "fastfetch/moon_gen.py" = {
      force = true;
      source = ./fastfetch/tools/moon_gen.py;
    };

    "fastfetch/cachyos.png" = {
      force = true;
      source = ./fastfetch/cachyos.png;
    };

    "fastfetch/oathkeeper.svg" = {
      force = true;
      source = ./fastfetch/oathkeeper.svg;
    };

    "fastfetch/oathkeeper-frames" = {
      force = true;
      source = ./fastfetch/oathkeeper-frames-ascii;
    };

    "fastfetch/oathkeeper-frames-png" = {
      force = true;
      source = ./fastfetch/oathkeeper-frames-png;
    };
  };
}
