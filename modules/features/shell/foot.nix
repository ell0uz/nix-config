{ config, ... }:
let
  flakeConfig = config;

  renderColors =
    c:
    let
      # foot wants RRGGBB without #; dendrix.colors already is that format.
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

      bright0 = h "base03";
      bright1 = h "base08";
      bright2 = h "base0B";
      bright3 = h "base0A";
      bright4 = h "base0D";
      bright5 = h "base0E";
      bright6 = h "base0C";
      bright7 = h "base07";
    };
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
    in
    {
      imports = [ wlib.wrapperModules.foot ];

      env = {
        FONTCONFIG_FILE = "${fontsConf}";
      };

      settings = {
        main = {
          shell = wrappedFish;
          term = "xterm-256color";
          title = "foot";
          font = "JetBrainsMono Nerd Font:size=11";
          letter-spacing = 0;
          dpi-aware = "no";
          pad = "25x25";
          bold-text-in-bright = "no";
        };

        colors-dark = renderColors config.dendrix.colors // {
          alpha = 0.82;
        };
        colors-light = renderColors config.dendrix.colors // {
          alpha = 0.82;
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
    {
      imports = [ flakeConfig.flake.wrappers.foot.install ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        wrappers.foot.enable = true;

        wrappers.foot.settings.main.font =
          lib.mkForce "${osConfig.dendrix.fonts.monospace.name}:size=${toString osConfig.dendrix.fonts.sizes.terminal}";

        wrappers.foot.env.FONTCONFIG_FILE = lib.mkForce "${pkgs.makeFontsConf {
          fontDirectories = [ osConfig.dendrix.fonts.monospace.package ];
        }}";

        # Terminal opacity follows dendrix.opacity.terminal.
        wrappers.foot.settings.colors-dark.alpha = lib.mkForce osConfig.dendrix.opacity.terminal;
        wrappers.foot.settings.colors-light.alpha = lib.mkForce osConfig.dendrix.opacity.terminal;
      };
    };
}
