{ config, lib, ... }:
let
  flakeConfig = config;
  b24 = import ../../_lib/dendrix-base24.nix { inherit lib; };

  # foot expects RRGGBB hex strings without a leading '#'; dendrix palettes are already formatted that way.
  renderColors =
    c:
    let
      h = n: c.${n};
    in
    {
      foreground = h "base05";
      background = h "base00";

      regular0 = h "base00"; # black
      regular1 = h "base08"; # red
      regular2 = h "base0B"; # green
      regular3 = h "base0A"; # yellow
      regular4 = h "base0D"; # blue
      regular5 = h "base0E"; # magenta
      regular6 = h "base0C"; # cyan
      regular7 = h "base05"; # white

      bright0 = h "base03"; # bright black
      bright1 = h "base08"; # bright red
      bright2 = h "base0B"; # bright green
      bright3 = h "base0A"; # bright yellow
      bright4 = h "base0D"; # bright blue
      bright5 = h "base0E"; # bright magenta
      bright6 = h "base0C"; # bright cyan
      bright7 = h "base07"; # bright white
    };

  resolveSchemePalette =
    scheme: override:
    (b24.resolve {
      inherit scheme override;
    }).palette;
in
{
  flake.wrappers.foot =
    {
      wlib,
      lib,
      pkgs,
      ...
    }:
    let
      wrappedFishPkg = flakeConfig.flake.packages.${pkgs.stdenv.hostPlatform.system}.fish;
      wrappedFish = lib.getExe' wrappedFishPkg "fish";

      fontsConf = pkgs.makeFontsConf {
        fontDirectories = [ pkgs.nerd-fonts.jetbrains-mono ];
      };

      # Fallback wrapper colors still resolve dark/light schemes so standalone evaluations stay valid.
      darkColors = resolveSchemePalette flakeConfig.dendrix.schemes.dark flakeConfig.dendrix.override;
      lightColors = resolveSchemePalette flakeConfig.dendrix.schemes.light flakeConfig.dendrix.override;
    in
    {
      imports = [ wlib.wrapperModules.foot ];

      env = {
        FONTCONFIG_FILE = "${fontsConf}";
      };

      settings = {
        main = {
          shell = lib.mkDefault wrappedFish;
          term = "xterm-256color";
          title = "foot";
          font = "JetBrainsMono Nerd Font:size=11";
          letter-spacing = 0;
          dpi-aware = "no";
          pad = "25x25";
          bold-text-in-bright = "no";
          initial-color-theme = lib.mkDefault (flakeConfig.dendrix.base24Meta.polarity or "dark");
        };

        colors-dark = lib.mapAttrs (_: lib.mkDefault) (renderColors darkColors) // {
          alpha = lib.mkDefault 0.82;
        };
        colors-light = lib.mapAttrs (_: lib.mkDefault) (renderColors lightColors) // {
          alpha = lib.mkDefault 0.82;
        };

        scrollback = {
          lines = 10000;
        };

        cursor = {
          style = "beam";
          blink = "no";
          beam-thickness = 1.5;
        };

        key-bindings = {
          scrollback-up-page = "Page_Up";
          scrollback-down-page = "Page_Down";
          clipboard-copy = "Control+c";
          clipboard-paste = "Control+v";
          search-start = "Control+f";
          font-increase = "Control+plus Control+equal Control+KP_Add";
          font-decrease = "Control+minus Control+KP_Subtract";
          font-reset = "Control+0 Control+KP_0";
        };

        search-bindings = {
          cancel = "Escape";
          find-prev = "Shift+F3";
          find-next = "F3 Control+G";
          delete-prev-word = "Control+BackSpace";
        };

        text-bindings = {
          "\\x03" = "Control+Shift+c";
        };
      };
    };

  flake.modules.homeManager.foot =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      # Use the resolved host palette directly (matching kitty on umbreon) so foot
      # doesn't mix a dark scheme with a light polarity/portal state.
      activeColors = renderColors osConfig.dendrix.colors;
      polarity = osConfig.dendrix.base24Meta.polarity or "dark";
    in
    {
      imports = [ flakeConfig.flake.wrappers.foot.install ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        wrappers.foot = {
          enable = true;

          settings = {
            main = {
              font = lib.mkForce "${osConfig.dendrix.fonts.monospace.name}:size=${toString osConfig.dendrix.fonts.sizes.terminal}";
              initial-color-theme = lib.mkForce polarity;
            };

            # Populate both slots with activeColors so portal/theme-switch signals
            # cannot unexpectedly swap in a mismatched dark/light scheme.
            colors-dark = activeColors // {
              alpha = lib.mkForce osConfig.dendrix.opacity.terminal;
            };
            colors-light = activeColors // {
              alpha = lib.mkForce osConfig.dendrix.opacity.terminal;
            };
          };

          env.FONTCONFIG_FILE = lib.mkForce "${pkgs.makeFontsConf {
            fontDirectories = [ osConfig.dendrix.fonts.monospace.package ];
          }}";
        };
      };
    };
}
