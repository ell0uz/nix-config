# Spotify + Spicetify wrapper aspect (themed with dendrix Base24 colors)
{ config, inputs, ... }:
let
  flakeConfig = config;

  mkSpotifyPkg =
    {
      lib,
      pkgs,
      c,
    }:
    let
      spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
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

      # Use base00 and base05 as ink candidates instead of base07, which can be
      # a chromatic/accent slot on light schemes (e.g., Catppuccin Latte).
      pickInk =
        bgHex: darkInkHex: lightInkHex:
        if base24 != null then
          "#${
            base24.bestInk bgHex [
              darkInkHex
              lightInkHex
            ]
          }"
        else if hexLum bgHex < 0.55 then
          "#${lightInkHex}"
        else
          "#${darkInkHex}";

      darkInk = c.base05;
      lightInk = c.base00;

      accent = c.base0D;
      accentInk = pickInk accent darkInk lightInk;
      errorBg = c.base08;
      errorInk = pickInk errorBg darkInk lightInk;
      shadowBg = c.base10 or c.base00;
    in
    inputs.spicetify-nix.lib.mkSpicetify pkgs {
      theme = spicePkgs.themes.starryNight;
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

        # Extra keys used by Bloom / Fluent so nothing falls back to defaults
        main-elevated = c.base01;
        highlight = c.base02;
        highlight-elevated = c.base02;
        inherit accent;
        accent-active = c.base0C;
        accent-inactive = c.base03;
        banner = accent;
        border-active = accent;
        border-inactive = c.base02;
        header = c.base04;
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
        wikify
        coverAmbience
        spicyLyrics
        ytVideo
      ];

      enabledCustomApps = with spicePkgs.apps; [
        marketplace
      ];
    };
in
{
  flake.wrappers.spotify =
    {
      lib,
      pkgs,
      wlib,
      ...
    }:
    {
      imports = [ wlib.modules.default ];

      package = lib.mkDefault (mkSpotifyPkg {
        inherit lib pkgs;
        c = flakeConfig.dendrix.colors;
      });
    };

  flake.modules.homeManager.spotify =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    {
      imports = [ flakeConfig.flake.wrappers.spotify.install ];

      wrappers.spotify = lib.mkIf (!osConfig.dendrix.isWSL) {
        enable = true;
        package = mkSpotifyPkg {
          inherit lib pkgs;
          c = osConfig.dendrix.colors;
        };
      };

      home.persistence."/persist" =
        lib.mkIf (!osConfig.dendrix.isWSL && osConfig.dendrix.hasImpermanence)
          {
            directories = [
              ".config/spotify"
              ".cache/spotify"
            ];
          };
    };
}
