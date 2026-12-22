{ config, inputs, ... }:
let
  flakeConfig = config;
in
{
  flake.wrappers.noctalia =
    { pkgs, wlib, ... }:
    {
      imports = [ wlib.wrapperModules.noctalia ];

      package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
      settings = {
        theme = {
          mode = "dark";
        };
      };
    };

  flake.modules.nixos.noctalia = { lib, ... }: {
    networking.networkmanager.enable = lib.mkDefault true;
    hardware.bluetooth.enable = lib.mkDefault true;
    services.power-profiles-daemon.enable = lib.mkDefault true;
    services.upower.enable = lib.mkDefault true;
  };

  flake.modules.homeManager.noctalia =
    {
      osConfig,
      lib,
      ...
    }:
    {
      imports = [
        flakeConfig.flake.wrappers.noctalia.install
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        wrappers.noctalia.enable = true;

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".local/state/noctalia"
            ".cache/noctalia"
          ];
        };
      };
    };
}
