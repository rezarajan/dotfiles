# Plasma 6 video wallpaper that pauses on maximized/fullscreen windows.
# Not in nixpkgs; built like nixpkgs' `kurve` (same author).
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  kdePackages,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "plasma-smart-video-wallpaper-reborn";
  version = "2.17.0";

  src = fetchFromGitHub {
    owner = "luisbocanegra";
    repo = "plasma-smart-video-wallpaper-reborn";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ACMu7/5IrF4+uLyE7AbIlicUWTuKpZAVz9B2VwXnxl0=";
  };

  nativeBuildInputs = [
    cmake
    kdePackages.extra-cmake-modules
  ];
  buildInputs = with kdePackages; [
    qtbase
    qtdeclarative
    qtmultimedia
    ki18n
    kcmutils
    knighttime
    libplasma
  ];
  dontWrapQtApps = true; # a QML package + plugin, loaded by plasmashell

  meta = {
    description = "Plasma 6 wallpaper plugin to play videos on your desktop";
    homepage = "https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
  };
})
