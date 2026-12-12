{ inputs, ... }: {
  flake.modules.homeManager.ayugram =
    { lib, config, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      home.packages = [
        inputs.ayugram-desktop.packages.${config.dendrix.system}.ayugram
      ];
    };
}
