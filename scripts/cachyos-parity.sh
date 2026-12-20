#!/usr/bin/env bash
# Which explicitly installed pacman packages does a NixOS host NOT provide?
# Run on the CachyOS install:  scripts/cachyos-parity.sh [host]   (default: workstation)
# A package counts as provided when any of its /usr/bin binaries or .desktop
# files exists in the host's system profile or home-manager profile.
# docs/cachyos-parity.md explains every remaining "missing" row.
set -euo pipefail
host="${1:-workstation}"
repo="$(cd -P "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

pacman -Qqe >"$tmp/explicit.txt"
# shellcheck disable=SC2046
pacman -Ql $(cat "$tmp/explicit.txt") 2>/dev/null |
  awk '$2 ~ /^\/usr\/bin\/[^\/]+$/ || $2 ~ /^\/usr\/share\/applications\/[^\/]+\.desktop$/ {print $1"\t"$2}' \
  >"$tmp/provides.tsv"

sys="$(nix build --no-link --print-out-paths "$repo#nixosConfigurations.$host.config.system.build.toplevel")"
hm="$(nix-store -qR "$sys" | grep -E -- '-home-manager-path$' | head -1)"
python3 -I "$repo/scripts/cachyos-parity.py" "$tmp/provides.tsv" "$tmp/explicit.txt" "$sys/sw" "$hm"
