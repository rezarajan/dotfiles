# NOTE: make sure to import nixGL in the flake module
{ config, pkgs, ... }:

{
  home.packages =
    let
      # Graphical Packages
      graphical-pkgs = [
        # pkgs.calibre
        # pkgs.discord-canary
        # pkgs.gpu-screen-recorder
        # pkgs.localsend
        # pkgs.obsidian
        # pkgs.thunderbird
        # pkgs.libreoffice-qt6-fresh
        # pkgs.obs-studio
        # pkgs.zed-editor
      ];

      # Dev Tools
      dev-tools = [
        # pkgs.aria2
        (let
          containerapp-relaxed = pkgs.azure-cli-extensions.containerapp.overrideAttrs (old: {
            pythonRelaxDeps = (old.pythonRelaxDeps or [ ]) ++ [ "kubernetes" ];
          });
        in
        pkgs.azure-cli.withExtensions [ containerapp-relaxed ])
        # pkgs.binutils
        pkgs.bun
        pkgs.cargo
        pkgs.croc
        pkgs.claude-code
        pkgs.phpPackages.composer
        pkgs.codex
        pkgs.crane
        pkgs.databricks-cli
        pkgs.dive
        pkgs.charm-freeze
        pkgs.fluxcd
        # pkgs.fzf
        pkgs.gh
        # pkgs.glow
        pkgs.herdr
        pkgs.hopper
        pkgs.hugo
        pkgs.jujutsu
        pkgs.k9s
        pkgs.kind
        # pkgs.kubectl
        pkgs.kubernetes-helm
        pkgs.gnum4
        pkgs.just
        pkgs.jq
        # pkgs.laravel
        pkgs.minikube
        pkgs.mermaid-cli
        pkgs.neovim
        pkgs.nil
        pkgs.nixd
        pkgs.nodejs_24
        # pkgs.pandoc
        pkgs.php
        pkgs.playwright-test
        pkgs.playwright-mcp
        pkgs.postgresql_18
        pkgs.ripgrep
        # pkgs.tailscale
        pkgs.tree-sitter
        pkgs.taskbook
        pkgs.uv
        pkgs.vhs
      ];

      # Personal Packages
      personal = [
        # pkgs.ani-cli
        pkgs.ani-skip
        pkgs.imagemagick
        pkgs.syncplay
        # pkgs.uxplay
        # pkgs.whipper # cd audio ripper
        # pkgs.yt-dlp
      ];
    in
      # Wraps graphical packages with xnixGL for non-NixOS systems
      # (map config.lib.nixGL.wrap graphical-pkgs) ++ dev-tools ++ personal;
      dev-tools ++ personal;

  # programs.mpv = {
  #   enable = true;
  #   package = config.lib.nixGL.wrap pkgs.mpv; # use nixGL
  # };
  programs.ghostty = {
    enable = false;
    # package = config.lib.nixGL.wrap pkgs.ghostty; # use nixGL
    settings = {
      theme = "catppuccin-latte";
      command = "${pkgs.zsh.outPath}/bin/zsh";
    };
  };

  programs.zsh.enable = false;
  programs.zsh.initContent = ''
    PATH=$HOME/.local/bin:$PATH
  '';
  programs.zoxide.enable = true;
  programs.starship.enable = true;
  programs.go.enable = true;
  programs.yazi.enable = true;
}
