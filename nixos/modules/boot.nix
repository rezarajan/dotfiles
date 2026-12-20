# Limine, as on the CachyOS install: every NixOS generation is a boot entry
# (the system "undo button"); hosts add extra entries (Windows) themselves.
{ config, lib, ... }:

{
  boot.loader.limine = {
    enable = true;
    efiSupport = true;
    maxGenerations = 15;
    enableEditor = false; # no kernel-command-line editing at the menu
  };
  boot.loader.efi.canTouchEfiVariables = true;

  # (systemd is the only initrd now: TPM2 LUKS unlock, ./disk.nix, just works)

  # quiet boot with a splash, like CachyOS (quiet splash nowatchdog)
  boot.plymouth.enable = lib.mkDefault true; # off in VMs (./hardware.nix)
  boot.kernelParams = [
    "quiet"
    "splash"
    "nowatchdog"
  ];
  boot.consoleLogLevel = 3;
}
