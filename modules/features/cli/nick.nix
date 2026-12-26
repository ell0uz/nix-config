{ config, ... }:
let
  flakeConfig = config;
in
{
  flake.modules.homeManager.nick =
    { osConfig, ... }:
    {
      imports = [
        flakeConfig.flake.wrappers.nick.install
      ];

      wrappers.nick = {
        enable = true;
        settings.defaults = {
          host = osConfig.dendrix.hostname;
          repo_root = "/home/${osConfig.dendrix.userName}/nix-config";
        };
      };
    };
}
