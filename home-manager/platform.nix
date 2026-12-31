# What this user environment runs on, and the few things that differ because
# of it. Set by the caller: nixos/modules/home.nix says "nixos"; standalone
# home-manager configs keep the default.
#
# The difference that matters is WHO OWNS THE SYSTEM BINARIES. On a generic
# distro (Arch/CachyOS) the desktop stack (Plasma, Qt plugins, kwriteconfig6,
# flatpak, ...) is the distro's, under /usr/bin, and nix must not shadow it.
# On NixOS it is all on the system profile, /run/current-system/sw.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.dotfiles;
  nixos = cfg.platform == "nixos";

  # binaries whose name differs between the distros
  renamed = lib.optionalAttrs nixos {
    qdbus6 = "qdbus"; # Arch suffixes Qt 6's qdbus; nixpkgs' qttools does not
  };
in
{
  options.dotfiles = {
    platform = lib.mkOption {
      type = lib.types.enum [
        "generic"
        "nixos"
      ];
      default = "generic";
      description = ''
        "generic": any non-NixOS Linux; the distro owns the desktop stack and
        the GUI apps. "nixos": the system profile owns them.
      '';
    };

    remote = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        Where the `dotfiles` installer menu (nixos/dotfiles.nix) clones this
        repository from.
      '';
    };

    repo = lib.mkOption {
      type = lib.types.str;
      # NixOS: the system's own clone, /etc/nixos (one copy, group-writable
      # for wheel); elsewhere a clone in home
      default = if nixos then "/etc/nixos" else "${config.home.homeDirectory}/git/dotfiles";
      description = ''
        Where this repository is checked out. Configs that should apply
        without a switch (nvim, ghostty, hypr, ...) are linked out of the
        store, straight into this checkout.
      '';
    };
  };

  config.lib.dotfiles = {
    inherit nixos;

    # Absolute path of a system binary (the distro's, or the NixOS system
    # profile's). Activation scripts and user units run with a minimal PATH,
    # so they must never rely on lookup.
    hostBin =
      name:
      let
        n = renamed.${name} or name;
      in
      if nixos then "/run/current-system/sw/bin/${n}" else "/usr/bin/${n}";

    # A live link into the checkout (edits apply without a switch).
    link = path: config.lib.file.mkOutOfStoreSymlink "${cfg.repo}/${path}";
  };
}
