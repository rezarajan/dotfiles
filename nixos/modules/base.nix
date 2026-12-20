# Everything every host shares that has no better home: Nix itself, locale,
# networking, storage health.
{
  config,
  lib,
  pkgs,
  overlays,
  inputs,
  ...
}:

{
  nixpkgs.overlays = overlays;
  # the machine's facter report sets it; this is for evaluating without one
  nixpkgs.hostPlatform = lib.mkOverride 1500 "x86_64-linux";
  nixpkgs.config.allowUnfree = true;

  # ── Nix ─────────────────────────────────────────────────────────────────
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
    trusted-users = [
      "root"
      "@wheel"
    ];
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  # ── Locale ──────────────────────────────────────────────────
  # no time zone: set it where the machine is (Plasma settings, timedatectl)
  i18n.defaultLocale = "en_GB.UTF-8";
  services.xserver.xkb.layout = "us";
  console.useXkbConfig = true;

  # ── Networking ──────────────────────────────────────────────────────────
  # nftables everywhere, never iptables: the NixOS firewall is generated as an
  # nftables ruleset, and everything that installs its own rules is pointed at
  # nftables too (tailscale: ./tailscale.nix, docker: ./dev.nix; libvirt
  # follows this option by itself).
  networking.nftables.enable = true;
  networking.firewall.enable = true;
  networking.networkmanager.enable = true;
  services.resolved.enable = true; # lets Tailscale MagicDNS names resolve
  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };

  # ── Storage health ──────────────────────────────────────────────────────
  # zram as CachyOS ships it: zstd, as big as RAM, preferred over disk swap.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 100;
    priority = 100;
  };
  services.fstrim.enable = true;
  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };

  boot.tmp.cleanOnBoot = true;
  hardware.enableRedistributableFirmware = true;
  services.journald.settings.Journal.SystemMaxUse = "500M";

  # NTFS: the Windows disk on the workstation; exFAT: USB sticks and SD cards.
  boot.supportedFilesystems = [
    "ntfs"
    "exfat"
  ];

  # The editor for root and sudoedit; the user's nvim config is home-manager's.
  programs.nano.enable = false;
  programs.neovim = {
    enable = true;
    defaultEditor = true;
  };

  # /etc/nixos is this repo's clone: owned by root, group-writable for wheel,
  # so the user edits and pulls it without sudo (and git must accept it)
  programs.git = {
    enable = true;
    config.safe.directory = "/etc/nixos";
  };

  environment.systemPackages = with pkgs; [
    git
    pciutils
    usbutils
    btrfs-progs
    compsize
    cryptsetup
    efibootmgr
    sbctl
    curl
    wget
    rsync
    aria2
    nmap
    tcpdump
    netcat-openbsd
    websocat
    wireguard-tools
    sshfs
    squashfsTools
    age
    sops
  ];

  # Never change this on an installed system; see `man configuration.nix`.
  system.stateVersion = lib.mkDefault "26.11";
}
