# Everything every host shares that has no better home: Nix itself, locale,
# networking, storage health.
{
  config,
  lib,
  pkgs,
  overlays,
  ...
}:

{
  nixpkgs.overlays = overlays;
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

  # ── Locale (as on the CachyOS install) ──────────────────────────────────
  time.timeZone = lib.mkDefault "America/Port_of_Spain";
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

  environment.systemPackages = with pkgs; [
    git
    htop
    btop
    pciutils
    usbutils
    btrfs-progs
    compsize
    cryptsetup
    efibootmgr
    smartmontools
    wget
    curl
    rsync
    vim
  ];

  # Never change this on an installed system; see `man configuration.nix`.
  system.stateVersion = lib.mkDefault "26.11";
}
