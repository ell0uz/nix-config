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
      programs.umbriel = {
        enable = true;
      };
    };
  flake.modules.homeManager.umbriel =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      imports = [
        inputs.umbriel.homeModules.default
      ];
      programs.umbriel = {
        enable = true;
        settings = {
          general.autostart = [ "noctalia" ];
        };
      };
    };
}
