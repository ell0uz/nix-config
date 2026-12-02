{ inputs, ... }: {
  flake.modules.nixos.umbriel =
    {
      config,
      lib,
      ...
    }:
    {
      imports = lib.optional (!config.dendrix.isWSL) inputs.umbriel.nixosModules.default;

      config = lib.mkIf (!config.dendrix.isWSL) {
        programs.umbriel = {
          enable = true;
        };
      };
    };

  flake.modules.homeManager.umbriel =
    { osConfig, lib, ... }:
    {
      imports = lib.optional (!osConfig.dendrix.isWSL) inputs.umbriel.homeModules.default;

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
