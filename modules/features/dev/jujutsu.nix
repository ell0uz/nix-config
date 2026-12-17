{ config, ... }:
let
  flakeConfig = config;
  inherit (config.identity) git;
in
{
  flake.wrappers.jujutsu =
    {
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.jujutsu ];

      settings = {
        user = {
          inherit (git) name email;
        };
      };
    };

  flake.modules.homeManager.jujutsu = {
    imports = [
      flakeConfig.flake.wrappers.jujutsu.install
    ];

    wrappers.jujutsu.enable = true;
  };
}
