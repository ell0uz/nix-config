{ inputs, ... }: {
  flake.modules.homeManager.noctalia =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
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
