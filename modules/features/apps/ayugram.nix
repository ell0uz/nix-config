{ inputs, ... }: {
  flake.modules.homeManager.ayugram =
    { lib, osConfig, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = [
        inputs.ayugram-desktop.packages.${osConfig.dendrix.system}.ayugram-desktop
      ];
    };
}
