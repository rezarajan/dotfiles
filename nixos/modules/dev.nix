# Development: containers and VMs. The toolchain itself (compilers, CLIs,
# editors) is the home-manager dev profile.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.dotfiles.host;
in
lib.mkIf cfg.profiles.dev.enable {
  virtualisation.docker = {
    enable = true;
    # Docker writes its own NAT/isolation rules; keep them in nftables with
    # everything else (Docker >= 29). See ./base.nix.
    daemon.settings.firewall-backend = "nftables";
  };
  # ...which dockerd drives through the nft CLI; without it on the unit's
  # PATH the daemon refuses to start ("failed to find nft tool").
  systemd.services.docker.path = [ pkgs.nftables ];
  hardware.nvidia-container-toolkit.enable = lib.elem "nvidia" config.services.xserver.videoDrivers;

  # libvirt follows networking.nftables for its firewall backend by itself.
  virtualisation.libvirtd = {
    enable = true;
    qemu.swtpm.enable = true; # Windows 11 guests
  };
  programs.virt-manager.enable = true;

  # Run foreign-arch containers/binaries.
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  # Prebuilt dynamic binaries (mason.nvim's language servers, uv's python,
  # VS Code-style extension servers) expect /lib64/ld-linux-x86-64.so.2.
  programs.nix-ld.enable = true;

  environment.systemPackages = with pkgs; [
    scrcpy
    deno
    pipx
    docker-sbx
    android-tools # adb (systemd >= 258 grants device access itself)
    docker-compose
    docker-buildx
  ];
}
