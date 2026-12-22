{ config, ... }:
let
  inherit (config.identity) git;
in
{
  flake.modules.homeManager.jujutsu = {
    programs.jujutsu = {
      enable = true;
      settings = {
        user = {
          inherit (git) name email;
        };
      };
    };
  };
}
