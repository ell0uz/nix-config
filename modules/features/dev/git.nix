# Git configuration aspect
{ config, ... }:
let
  flakeConfig = config;
  inherit (config.identity) git;
in
{
  flake.wrappers.git =
    {
      pkgs,
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.git ];

      runtimePkgs = [ pkgs.git-lfs ];

      settings = {
        user = {
          inherit (git) name email;
        };
        init.defaultBranch = "main";
        pull.rebase = true;
        filter.lfs = {
          clean = "git-lfs clean -- %f";
          smudge = "git-lfs smudge -- %f";
          process = "git-lfs filter-process";
          required = true;
        };
      };
    };

  flake.modules.homeManager.git = {
    imports = [
      flakeConfig.flake.wrappers.git.install
    ];

    wrappers.git.enable = true;
  };
}
