{ inputs, ... }: {
  flake.modules.homeManager.noctalia =
    { osConfig, lib, ... }:
    {
      imports = [
        inputs.noctalia.homeModules.default
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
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
    };
}
