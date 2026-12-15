{ inputs, ... }:
{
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
    {
      osConfig,
      lib,
      ...
    }:
    {
      imports = [
        inputs.umbriel.homeModules.default
      ];

      options.dendrix.umbriel.outputs = lib.mkOption {
        type = lib.types.attrsOf (lib.types.attrsOf lib.types.anything);
        default = { };
        description = "Per-host monitor output configurations for Umbriel.";
      };

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        programs.umbriel = {
          enable = true;
        };
      };
    };
}
