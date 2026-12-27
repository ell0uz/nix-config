# Spotify + Spicetify wrapper aspect (themed with dendrix Base24 colors)
{ config, inputs, ... }:
let
  flakeConfig = config;
in
{
  flake.wrappers.spotify =
    {
      lib,
      pkgs,
      wlib,
      ...
    }:
    let
      spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
      c = flakeConfig.dendrix.colors;
    in
    {
      imports = [ wlib.modules.default ];

      package = lib.mkDefault (
        inputs.spicetify-nix.lib.mkSpicetify pkgs {
          theme = spicePkgs.themes.sleek;
          colorScheme = "custom";
          customColorScheme = {
            text = c.base05;
            subtext = c.base04;
            sidebar-text = c.base05;
            main = c.base00;
            sidebar = c.base01;
            player = c.base01;
            card = c.base01;
            shadow = c.base00;
            selected-row = c.base02;
            button = c.base0D;
            button-active = c.base0D;
            button-disabled = c.base03;
            tab-active = c.base0D;
            notification = c.base0D;
            notification-error = c.base08;
            misc = c.base02;
          };

          enabledExtensions = with spicePkgs.extensions; [
            adblockify
            hidePodcasts
            shuffle
            powerBar
            keyboardShortcut
            beautifulLyrics
            queueTime
            playNext
            volumePercentage
            aiBandBlocker
            copyToClipboard
          ];
        }
      );
    };

  flake.modules.homeManager.spotify =
    { lib, osConfig, ... }:
    {
      imports = [ flakeConfig.flake.wrappers.spotify.install ];

      wrappers.spotify.enable = lib.mkIf (!osConfig.dendrix.isWSL) true;

      home.persistence."/persist" =
        lib.mkIf (!osConfig.dendrix.isWSL && osConfig.dendrix.hasImpermanence)
          {
            directories = [
              ".config/spotify"
              ".local/share/spotify"
            ];
          };
    };
}
