{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.dotfiles.host;
in
{
  programs.fish.enable = true; # the login shell, as on CachyOS

  users.users.${cfg.user} = {
    isNormalUser = true;
    description = "Reza";
    shell = pkgs.fish;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "audio"
      "input"
      "lp"
      "storage"
      "kvm"
    ]
    ++ lib.optionals cfg.profiles.dev.enable [
      "docker"
      "libvirtd"
    ];
    # A fresh install has no password: set one with `nixos-enter` + `passwd`
    # (or before first boot, `nixos-install` asks for root's). The VM gets a
    # known one (./vm.nix).
  };

  # /home is its own subvolume (./disk.nix), mounted by systemd after the
  # initrd has already run activation — which is where NixOS creates home
  # directories. On a fresh or restored @home the directory would land on @,
  # hidden under the mount, and the user would log in with HOME=/ (seen in
  # the dev VM). tmpfiles runs after local-fs.target, on the real /home.
  systemd.tmpfiles.rules = [
    "d /home/${cfg.user} 0700 ${cfg.user} users -"
  ];
}
