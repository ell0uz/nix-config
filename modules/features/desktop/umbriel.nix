{ inputs, ... }: {
  flake.modules.nixos.umbriel =
    {
      config,
      lib,
      ...
    }:
    {
      imports = [
        inputs.umbriel.nixosModules.default
      ];

      config = lib.mkIf (!config.dendrix.isWSL) {
        programs.umbriel = {
          enable = true;
        };
      };
    };

  flake.modules.homeManager.umbriel =
    { osConfig, lib, ... }:
    {
      imports = [
        inputs.umbriel.homeModules.default
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        programs.umbriel = {
          enable = true;
          settings = {
            general.autostart = [ "noctalia" ];
          };
        };
      };
    };
}
