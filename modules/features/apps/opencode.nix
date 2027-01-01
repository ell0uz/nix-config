{
  config,
  lib,
  ...
}:
let
  flakeConfig = config;
  b24 = import ../../_lib/dendrix-base24.nix { inherit lib; };

  hex = v: "#${v}";

  mkOpencodeTheme =
    {
      schemes,
      override ? { },
    }:
    let
      dark =
        (b24.resolve {
          scheme = schemes.dark;
          inherit override;
        }).palette;
      light =
        (b24.resolve {
          scheme = schemes.light;
          inherit override;
        }).palette;

      variant =
        c:
        let
          slot = name: fallback: c.${name} or c.${fallback};
        in
        {
          primary = hex (slot "base0B" "base05");
          secondary = hex (slot "base09" "base05");
          accent = hex (slot "base0C" "base0D");
          error = hex (slot "base08" "base05");
          warning = hex (slot "base0A" "base09");
          success = hex (slot "base0B" "base0D");
          info = hex (slot "base0D" "base0C");

          text = hex (slot "base05" "base07");
          textMuted = hex (slot "base04" "base03");

          background = hex (slot "base00" "base01");
          backgroundPanel = hex (slot "base10" "base01");
          backgroundElement = hex (slot "base01" "base00");

          border = hex (slot "base02" "base01");
          borderActive = hex (slot "base0B" "base0D");
          borderSubtle = hex (slot "base01" "base00");

          diffAdded = hex (slot "base0B" "base0D");
          diffRemoved = hex (slot "base08" "base09");
          diffContext = hex (slot "base03" "base04");
          diffHunkHeader = hex (slot "base0C" "base0D");
          diffHighlightAdded = hex (slot "base14" "base0B");
          diffHighlightRemoved = hex (slot "base12" "base08");
          diffAddedBg = hex (slot "base01" "base00");
          diffRemovedBg = hex (slot "base01" "base00");
          diffContextBg = hex (slot "base00" "base01");
          diffLineNumber = hex (slot "base03" "base04");
          diffAddedGutterBg = hex (slot "base01" "base00");
          diffRemovedGutterBg = hex (slot "base01" "base00");

          markdownLink = hex (slot "base0D" "base0C");
          markdownLinkText = hex (slot "base0C" "base0D");
          markdownCode = hex (slot "base0E" "base0C");
          markdownBlockQuote = hex (slot "base03" "base04");
        };
    in
    {
      defs = { };
      theme = {
        dark = variant dark;
        light = variant light;
      };
    };

  mkOpencodeThemeJson = args: builtins.toJSON (mkOpencodeTheme args);
in
{
  flake.wrappers.opencode =
    {
      wlib,
      pkgs,
      ...
    }:
    let
      defaultThemeFile = pkgs.writeText "dendrix-opencode-theme.json" (mkOpencodeThemeJson {
        inherit (flakeConfig.dendrix) schemes override;
      });
    in
    {
      imports = [ wlib.wrapperModules.opencode ];

      settings = {
        theme = "dendrix";
      };

      "tui-settings" = {
        theme = "dendrix";
      };

      # Materialize the theme inside the wrapper derivation's share tree.
      constructFiles.dendrixTheme = {
        relPath = "share/opencode/themes/dendrix.json";
        content = lib.mkDefault (builtins.readFile defaultThemeFile);
      };

      # Point OpenCode's config dir at a constructed directory containing themes/dendrix.json,
      # using the wrapper's own buildCommand hook after constructFiles.
      buildCommand.linkOpencodeThemeDir = {
        after = [ "constructFiles" ];
        data = ''
          mkdir -p "$out/share/opencode-config/themes"
          cp "$out/share/opencode/themes/dendrix.json" "$out/share/opencode-config/themes/dendrix.json"
        '';
      };

      env.OPENCODE_CONFIG_DIR = "${placeholder "out"}/share/opencode-config";

      runtimePkgs = with pkgs; [
        ripgrep
        fd
        git
      ];
    };

  flake.modules.nixos.opencode = { };

  flake.modules.homeManager.opencode =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      hmThemeFile = pkgs.writeText "dendrix-opencode-theme.json" (mkOpencodeThemeJson {
        inherit (osConfig.dendrix) schemes override;
      });
    in
    {
      imports = [ flakeConfig.flake.wrappers.opencode.install ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        wrappers.opencode = {
          enable = true;
          constructFiles.dendrixTheme.content = builtins.readFile hmThemeFile;
        };

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".local/share/opencode"
            ".local/state/opencode"
          ];
        };
      };
    };
}
