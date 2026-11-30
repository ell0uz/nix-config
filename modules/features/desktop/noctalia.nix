{ inputs, ... }: {
  flake.modules.homeManager.noctalia =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      imports = [
        inputs.noctalia.homeModules.default
      ];

      programs.noctalia = {
        enable = true;
        systemd.enable = true;

        settings = {
          theme = {
            mode = "dark";
          };
        };
      };
    };
}
