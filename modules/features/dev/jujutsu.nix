{ config, ... }:
let
  flakeConfig = config;
  inherit (config.identity) git;
in
{
  flake.wrappers.jujutsu =
    {
      pkgs,
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.jujutsu ];

      runtimePkgs = [ pkgs.delta ];

      settings = {
        user = {
          inherit (git) name email;
        };
        ui = {
          diff-formatter = ":git";
          pager = [
            "delta"
            "--side-by-side"
            "--line-numbers"
            "--navigate"
            "--hyperlinks"
            "--syntax-theme=base16"
          ];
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
