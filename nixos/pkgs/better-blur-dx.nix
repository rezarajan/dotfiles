# The KWin effect that force-blurs Chromium and Electron windows
# (home-manager/desktop/kde.nix). Built against this system's KWin, so a KWin
# update rebuilds it. Same release and patch as ../../kde/better-blur-dx, which
# is the Arch build: bump both together.
{
  lib,
  stdenv,
  fetchurl,
  cmake,
  kdePackages,
  libepoxy,
  vulkan-headers,
}:

stdenv.mkDerivation rec {
  pname = "kwin-effects-better-blur-dx";
  version = "2.6.0";

  src = fetchurl {
    url = "https://github.com/xarblu/kwin-effects-better-blur-dx/archive/refs/tags/v${version}.tar.gz";
    sha256 = "ab205ef7ca700cfe8cdb8201934b59a9d734ddf3a98afc5cdf65b153538fe497";
  };
  patches = [ ../../kde/better-blur-dx/csd-blur-offset.patch ];

  nativeBuildInputs = [
    cmake
    kdePackages.extra-cmake-modules
    kdePackages.wrapQtAppsHook
    kdePackages.qttools
  ];
  buildInputs = [
    kdePackages.kwin
    kdePackages.kio
    kdePackages.knotifications
    kdePackages.kcrash
    kdePackages.kglobalaccel
    kdePackages.kcmutils
    libepoxy
    vulkan-headers
  ];
  cmakeFlags = [ (lib.cmakeBool "BBDX_X11" false) ];

  meta = {
    description = "KWin blur effect that can force blur by window class";
    homepage = "https://github.com/xarblu/kwin-effects-better-blur-dx";
    license = lib.licenses.gpl3Plus;
  };
}
