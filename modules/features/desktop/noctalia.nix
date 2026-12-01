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
          # Launch noctalia only when needed
          systemd.enable = false;

          settings = {
            theme = {
              mode = "dark";
            };
          };
        };
      };
    };
}
