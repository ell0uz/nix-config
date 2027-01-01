{
  config,
  ...
}:
let
  flakeConfig = config;
in
{
  flake.wrappers.opencode =
    {
      wlib,
      pkgs,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.opencode ];

      settings = { };
      tui-settings = { };

      runtimePkgs = with pkgs; [
        ripgrep
        fd
        git
      ];
    };

  flake.modules.nixos.opencode = { };

  flake.modules.homeManager.opencode =
    { osConfig, lib, ... }:
    {
      imports = [ flakeConfig.flake.wrappers.opencode.install ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        wrappers.opencode.enable = true;

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".local/share/opencode"
            ".local/state/opencode"
          ];
        };
      };
    };
}
