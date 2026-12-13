# Git configuration aspect
{ config, ... }:
let
  inherit (config.identity) git;
in
{
  flake.modules.homeManager.git = {
    programs.git = {
      enable = true;
      settings = {
        user = {
          inherit (git) name email;
        };
        init.defaultBranch = "main";
        pull.rebase = true;
      };
      lfs.enable = true;
    };
  };
}
