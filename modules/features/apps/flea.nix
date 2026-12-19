{ config, inputs, ... }:
let
  flakeConfig = config;
in
{
  flake.wrappers.flea =
    {
      config,
      wlib,
      lib,
      pkgs,
      ...
    }:
    let
      tomlFormat = pkgs.formats.toml { };

      fontsConf = pkgs.makeFontsConf {
        fontDirectories = [
          pkgs.nerd-fonts.jetbrains-mono
        ];
      };
    in
    {
      imports = [ wlib.modules.default ];

      options.keys = lib.mkOption {
        inherit (tomlFormat) type;
        default = { };
        description = "Custom key bindings written to ~/.config/flea/keys.toml by the Home Manager module.";
      };

      config = {
        package = lib.mkDefault inputs.flea.packages.${pkgs.stdenv.hostPlatform.system}.default;

        env = {
          FONTCONFIG_FILE = "${fontsConf}";
        };

        runtimePkgs = with pkgs; [
          bat
          jq
          p7zip
          ripgrep
          unzip
          wl-clipboard-rs
          xdg-utils
        ];
      };
    };

  flake.modules.homeManager.flea =
    {
      config,
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      tomlFormat = pkgs.formats.toml { };
    in
    {
      imports = [
        flakeConfig.flake.wrappers.flea.install
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        wrappers.flea.enable = true;

        xdg.configFile."flea/keys.toml" = lib.mkIf (config.wrappers.flea.keys != { }) {
          source = tomlFormat.generate "flea-keys.toml" config.wrappers.flea.keys;
        };

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".local/share/flea"
            ".local/state/flea"
          ];
        };
      };
    };
}
