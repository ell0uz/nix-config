{ inputs, ... }:
{
  flake.modules.nixos.umbriel =
    { config, lib, ... }:
    {
      imports = [
        inputs.umbriel.nixosModules.default
      ];

      config = lib.mkIf (!config.dendrix.isWSL) {
        programs.umbriel.enable = true;
      };
    };

  flake.modules.homeManager.umbriel =
    {
      config,
      osConfig,
      lib,
      ...
    }:
    let
      outputs = config.programs.umbriel.settings.output or { };
      hasHiDPI = lib.any (out: (out.scale or 1) > 1) (lib.attrValues outputs);
    in
    {
      imports = [
        inputs.umbriel.homeModules.default
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        programs.umbriel = {
          enable = true;
          settings = {
            include.optional.files = [ "~/.config/umbriel/noctalia.toml" ];
            general.xwayland_native_resolution = lib.mkDefault (!hasHiDPI);
          };
        };
      };
    };
}
