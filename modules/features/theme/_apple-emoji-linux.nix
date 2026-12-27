{
  lib,
  stdenvNoCC,
  fetchurl,
}:

stdenvNoCC.mkDerivation rec {
  pname = "apple-emoji-linux";
  version = "macos-26-20260722-484daf4e";

  src = fetchurl {
    url = "https://github.com/samuelngs/apple-emoji-ttf/releases/download/${version}/AppleColorEmoji-Linux.ttf";
    hash = "sha256-43x69iZaxKCvbVe8ZehhCad22ZZug0MzRVf2PaSCUW8=";
  };

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm644 "$src" "$out/share/fonts/truetype/AppleColorEmoji.ttf"
    runHook postInstall
  '';

  meta = with lib; {
    description = "Apple Color Emoji font built for Linux";
    homepage = "https://github.com/samuelngs/apple-emoji-ttf";
    license = licenses.unfree;
    platforms = platforms.linux;
  };
}
