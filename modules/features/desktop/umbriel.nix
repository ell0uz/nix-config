{ inputs, ... }: {
  flake.modules.nixos.umbriel =
    {
      config,
      lib,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      imports = [
        inputs.umbriel.nixosModules.default
      ];
      config.programs.umbriel = {
        enable = true;
      };
    };
  flake.modules.homeManager.umbriel =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      imports = [
        inputs.umbriel.homeModules.default
      ];
      config.programs.umbriel = {
        enable = true;
        settings = {
          general.autostart = [ "noctalia" ];
        };
      };
    };
}
