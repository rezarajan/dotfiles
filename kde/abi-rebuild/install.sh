#!/usr/bin/env bash
# Install the rebuild hook (CachyOS/Arch). Run again after editing a recipe.
#   sudo kde/abi-rebuild/install.sh
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run with sudo" >&2; exit 1; }
src=$(dirname "$(readlink -f "$0")")
dst=/usr/local/lib/dotfiles-abi

# build dependencies up front: the unattended build installs none
pacman -S --needed --noconfirm base-devel cmake extra-cmake-modules ninja \
    vulkan-headers qt6-tools qt6-shadertools spirv-tools cli11 wayland-protocols

rm -rf -- "$dst"
install -d "$dst/quickshell" "$dst/better-blur-dx" /etc/pacman.d/hooks
install -m755 "$src/rebuild" "$dst/rebuild"
install -m644 "$src/quickshell/PKGBUILD" "$dst/quickshell/"
install -m644 "$src"/../better-blur-dx/{PKGBUILD,*.patch,*.install} "$dst/better-blur-dx/"
install -m644 "$src/90-dotfiles-abi.hook" /etc/pacman.d/hooks/
"$dst/rebuild"
