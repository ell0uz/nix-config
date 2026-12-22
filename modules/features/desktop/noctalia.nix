{ inputs, ... }:
{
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
        inputs.noctalia.homeModules.default
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        programs.noctalia = {
          enable = true;
          settings = {
            theme = {
              mode = "dark";
            };
          };
        };

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".local/state/noctalia"
            ".cache/noctalia"
          ];
        };
      };
    };
}
