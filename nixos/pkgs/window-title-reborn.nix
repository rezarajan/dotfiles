# The panel's window-title widget (org.kde.plasma.windowtitlereborn). Not in
# nixpkgs; QML only, so installing it is a copy.
{
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "plasma-window-title-reborn";
  version = "1.0.0-plasma6.6";

  src = fetchFromGitHub {
    owner = "ShrekBytes";
    repo = "window-title-reborn";
    tag = "v${finalAttrs.version}";
    hash = "sha256-dJBkdYp2IxCtoFLJmIbMAmmdSleSgyPxDTRH79H8ILM=";
  };

  installPhase = ''
    mkdir -p $out/share/plasma/plasmoids/org.kde.plasma.windowtitlereborn
    cp -r metadata.json contents $out/share/plasma/plasmoids/org.kde.plasma.windowtitlereborn/
  '';
})
