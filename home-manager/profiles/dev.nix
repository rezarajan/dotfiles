# The portable development environment: CLI toolchain, shell and editor.
# Nothing here is graphical, so it works unchanged on any Linux with Nix,
# NixOS or not. This is the whole point of the split: a non-NixOS machine gets
# the nix experience for development, and NixOS gets the rest on top.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (config.lib.dotfiles) link nixos;
in
{
  imports = [
    ../shell # fish + the animated fastfetch greeting
    ../dotfiles/zellij
    ../dotfiles/yazi
  ];

  config = lib.mkIf config.dotfiles.profiles.dev.enable {
    home.packages =
      with pkgs;
      [
        # aria2
        (
          let
            containerapp-relaxed = azure-cli-extensions.containerapp.overrideAttrs (old: {
              pythonRelaxDeps = (old.pythonRelaxDeps or [ ]) ++ [ "kubernetes" ];
            });
          in
          azure-cli.withExtensions [ containerapp-relaxed ]
        )
        # binutils
        bun
        cargo
        croc
        claude-code
        phpPackages.composer
        codex
        crane
        databricks-cli
        dive
        charm-freeze
        fd # telescope / venv-selector in nvim
        fluxcd
        # fzf
        gh
        # glow
        herdr
        hopper
        hugo
        jujutsu
        k9s
        kind
        # kubectl
        kubernetes-helm
        gnum4
        just
        jq
        minikube
        mermaid-cli
        neovim
        nil
        nixd
        nodejs_24
        # pandoc
        php
        playwright-test
        playwright-mcp
        postgresql_18
        ripgrep
        tree-sitter
        taskbook
        uv
        vhs
      ]
      # A C toolchain for nvim (treesitter parsers, telescope-fzf-native,
      # LuaSnip's jsregexp). On other distros the distro's gcc/make are used:
      # a nix gcc earlier in PATH would shadow them for everything else too.
      ++ lib.optionals nixos [
        gcc
        gnumake
        unzip # mason extracts its downloads with it
        # from pacman on the CachyOS host
        zellij
      ];

    programs.zoxide.enable = true;
    programs.starship.enable = true;
    programs.go.enable = true;
    programs.yazi.enable = true;

    xdg.configFile = {
      # out-of-store: edits apply on the next launch, and vim.pack writes its
      # lockfile (nvim-pack-lock.json) back into the repo
      "nvim".source = link "nvim";
      "starship.toml".source = link "starship/starship.toml";
      "freeze/user.json".source = link "freeze/user.json";
    };
  };
}
