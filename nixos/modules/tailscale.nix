# Tailscale on every host, on nftables.
#
# tailscaled picks its firewall backend at start-up by probing, and on a host
# that still has the iptables binaries it can land on iptables(-nft) — rules
# that the NixOS nftables ruleset (networking.nftables, ./base.nix) neither
# sees nor orders against. Pin it: TS_DEBUG_FIREWALL_MODE=nftables makes it
# program nftables directly.
#
# First login: `sudo tailscale up` (or `--ssh` for Tailscale SSH).
{ config, lib, ... }:

{
  services.tailscale = {
    enable = true;
    openFirewall = true; # UDP 41641, for direct (non-relayed) connections
    useRoutingFeatures = "client"; # use exit nodes / subnet routes
  };

  systemd.services.tailscaled.environment.TS_DEBUG_FIREWALL_MODE = "nftables";

  assertions = [
    {
      assertion = config.networking.nftables.enable;
      message = "tailscale is configured for nftables; keep networking.nftables.enable = true.";
    }
  ];

}
