{ config, ... }:
let
  flakeConfig = config;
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
        fontDirectories = [
          pkgs.nerd-fonts.jetbrains-mono
        ];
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

        colors-dark = {
          alpha = 0.9;
          blur = true;
        };

        colors-light = {
          alpha = 0.9;
          blur = true;
          # TODO: implement stylix and stuff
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
      ...
    }:
    {
      imports = [
        flakeConfig.flake.wrappers.foot.install
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        wrappers.foot.enable = true;
      };
    };
}
