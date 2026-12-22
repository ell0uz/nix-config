{ inputs, ... }:
{
  flake.modules.homeManager.cliamp =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      tomlFormat = pkgs.formats.toml { };
      cliampConfig = tomlFormat.generate "cliamp-config.toml" {
        visualizer = "YinYang";
        theme = "";
        provider = "cliamp";
        initial_directory = "~/Music";

        downloads = {
          directory = "";
        };

        podcast = {
          country = "uz";
        };
      };
    in
    {
      home.packages = [
        inputs.cliamp.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];

      # Write config.toml via Home Manager instead of pointing CLIAMP_CONFIG_DIR
      # at a read-only store path, since cliamp writes history.toml, cliamp.log,
      # bookmarks_migrated, and *.lock files in the same directory.
      xdg.configFile."cliamp/config.toml".source = cliampConfig;

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".config/cliamp" ];
      };
    };
}
