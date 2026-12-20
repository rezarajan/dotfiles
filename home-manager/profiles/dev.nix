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
      # from pacman on the CachyOS host
      ++ lib.optionals nixos [ zellij ];

    programs.starship.enable = true;
    programs.go.enable = true;
    programs.yazi.enable = true;

    xdg.configFile = {
      "starship.toml".source = link "starship/starship.toml";
      "freeze/user.json".source = link "freeze/user.json";
    };
  };
}
