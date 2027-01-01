{
  config,
  lib,
  ...
}:
let
  flakeConfig = config;

  b24 = import ../../_lib/dendrix-base24.nix { inherit lib; };
  opencodeTheme = import ../../_lib/dendrix-opencode-theme.nix { inherit lib b24; };

  themeJson = builtins.toJSON (
    opencodeTheme.mkTheme {
      inherit (flakeConfig.dendrix) schemes override;
    }
  );
in
{
  flake.wrappers.opencode =
    { wlib, pkgs, ... }:
    {
      imports = [ wlib.wrapperModules.opencode ];

      # OpenCode 2 reads CLI settings from cli.json and merges this env var over it.
      # mode = "system" follows the terminal's dark/light appearance, matching the
      # rest of the dendrix theme stack. OPENCODE_CONFIG_DIR is deliberately not set:
      # it would replace ~/.config/opencode and hide user cli.json/agents/commands.
      envDefault.OPENCODE_CLI_CONFIG_CONTENT = builtins.toJSON {
        theme = {
          name = "dendrix";
          mode = "system";
        };
      };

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

        xdg.configFile."opencode/themes/dendrix.json".text = themeJson;

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".config/opencode"
            ".local/share/opencode"
            ".local/state/opencode"
          ];
        };
      };
    };
}
