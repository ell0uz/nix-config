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
      base24 = inputs.self.lib.base24 or null;

      hexLum =
        hex:
        let
          h = lib.toUpper (lib.removePrefix "#" hex);
          r = (lib.fromHexString (lib.substring 0 2 h)) / 255.0;
          g = (lib.fromHexString (lib.substring 2 2 h)) / 255.0;
          b = (lib.fromHexString (lib.substring 4 2 h)) / 255.0;
        in
        0.299 * r + 0.587 * g + 0.114 * b;

      pickInk =
        bgHex: darkHex: lightHex:
        if base24 != null then
          "#${
            base24.bestInk bgHex [
              darkHex
              lightHex
            ]
          }"
        else if hexLum bgHex < 0.55 then
          "#${lightHex}"
        else
          "#${darkHex}";

      accent = c.base0D;
      accentInk = pickInk accent c.base00 c.base07;
      errorBg = c.base08;
      errorInk = pickInk errorBg c.base00 c.base07;
      shadowBg = c.base10 or c.base00;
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
            shadow = shadowBg;
            selected-row = c.base02;
            button = accent;
            button-active = c.base0C;
            button-disabled = c.base04;
            button-text = accentInk;
            tab-active = accent;
            notification = accent;
            notification-error = errorBg;
            notification-text = accentInk;
            notification-error-text = errorInk;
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
