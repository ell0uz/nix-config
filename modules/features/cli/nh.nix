{ config, ... }:
let
  flakeConfig = config;
in
{
  flake.wrappers.nh =
    {
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.nh ];
      ask = true;
      rom = true;
      searchChannel = "nixos-unstable";
      # flake and ask can also be passed via wrappers.nh.* in the Home Manager module below
    };

  flake.modules.homeManager.nh =
    { osConfig, lib, ... }:
    {
      imports = [
        flakeConfig.flake.wrappers.nh.install
      ];

      wrappers.nh = {
        enable = true;
        flake = "/home/${osConfig.dendrix.userName}/nix-config";
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ "nix-config" ];
      };
    };
}
