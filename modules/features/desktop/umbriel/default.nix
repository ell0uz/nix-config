{ config, inputs, ... }:
let
  flakeConfig = config;
in
{
  flake.wrappers.umbriel =
    {
      config,
      lib,
      pkgs,
      wlib,
      ...
    }:
    let
      outputs = config.settings.output or { };
      hasHiDPI = lib.any (out: (out.scale or 1) > 1) (lib.attrValues outputs);
    in
    {
      imports = [ wlib.wrapperModules.umbriel ];
      package = inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default;
      passthru.providedSessions = lib.mkDefault (
        config.package.passthru.providedSessions or [ "umbriel" ]
      );
      settings.general.xwayland_native_resolution = lib.mkDefault (!hasHiDPI);
    };

  flake.modules.nixos.umbriel =
    { config, lib, ... }:
    {
      imports = [
        inputs.umbriel.nixosModules.default
        flakeConfig.flake.wrappers.umbriel.install
      ];

      config = lib.mkIf (!config.dendrix.isWSL) {
        wrappers.umbriel.enable = true;

        programs.umbriel = {
          enable = true;
          package = config.wrappers.umbriel.wrapper;
        };
      };
    };
  flake.modules.homeManager.umbriel = {
    home.file.".config/umbriel/config.toml".text = ''
      [include.optional]
      files = ["~/.config/umbriel/noctalia.toml"]
    '';

  };
}
