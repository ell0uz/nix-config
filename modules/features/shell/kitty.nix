{ config, lib, ... }:
let
  flakeConfig = config;

  # kitty wants #RRGGBB (with #). dendrix.colors is RRGGBB without #.
  renderColors =
    c:
    let
      h = n: "#${c.${n}}";
    in
    {
      foreground = h "base05";
      background = h "base00";

      color0 = h "base00"; # black
      color1 = h "base08"; # red
      color2 = h "base0B"; # green
      color3 = h "base0A"; # yellow
      color4 = h "base0D"; # blue
      color5 = h "base0E"; # magenta
      color6 = h "base0C"; # cyan
      color7 = h "base05"; # white

      color8 = h "base03"; # bright black
      color9 = h "base08"; # bright red
      color10 = h "base0B"; # bright green
      color11 = h "base0A"; # bright yellow
      color12 = h "base0D"; # bright blue
      color13 = h "base0E"; # bright magenta
      color14 = h "base0C"; # bright cyan
      color15 = h "base07"; # bright white

      cursor = h "base05";
      cursor_text_color = h "base00";
      selection_foreground = h "base00";
      selection_background = h "base05";
    };
in
{
  flake.wrappers.kitty =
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
      imports = [ wlib.wrapperModules.kitty ];

      font = {
        name = "JetBrainsMono Nerd Font";
        size = 11.0;
      };

      environment = {
        FONTCONFIG_FILE = "${fontsConf}";
      };

      settings =
        lib.mapAttrs (_: lib.mkDefault) (renderColors flakeConfig.dendrix.colors)
        // {
          background_opacity = lib.mkDefault 0.82;
          inactive_text_alpha = 0.85;
          cursor_shape = "beam";
          cursor_trail = 1;
          window_margin_width = 21.75;
          confirm_os_window_close = 0;
          allow_remote_control = "socket-only";
          shell = lib.mkDefault wrappedFish;
        };

      keybindings = {
        "ctrl+c" = "copy_or_interrupt";
        "page_up" = "scroll_page_up";
        "page_down" = "scroll_page_down";
        "ctrl+plus" = "change_font_size all +1";
        "ctrl+equal" = "change_font_size all +1";
        "ctrl+kp_add" = "change_font_size all +1";
        "ctrl+minus" = "change_font_size all -1";
        "ctrl+underscore" = "change_font_size all -1";
        "ctrl+kp_subtract" = "change_font_size all -1";
        "ctrl+0" = "change_font_size all 0";
        "ctrl+kp_0" = "change_font_size all 0";
      };
    };

  flake.modules.homeManager.kitty =
    {
      config,
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      fishPkg =
        if config.wrappers ? fish && config.wrappers.fish.enable then
          config.wrappers.fish.wrapper
        else
          flakeConfig.flake.packages.${pkgs.stdenv.hostPlatform.system}.fish;
    in
    {
      imports = [
        flakeConfig.flake.wrappers.kitty.install
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        wrappers.kitty = {
          enable = true;

          # Font from dendrix.fonts — flake wrapper hardcodes JetBrainsMono 11.0.
          font.name = lib.mkForce osConfig.dendrix.fonts.monospace.name;
          font.size = lib.mkForce osConfig.dendrix.fonts.sizes.terminal;

          # Per-host font package for fontconfig.
          environment.FONTCONFIG_FILE = lib.mkForce "${pkgs.makeFontsConf {
            fontDirectories = [ osConfig.dendrix.fonts.monospace.package ];
          }}";

          settings = renderColors osConfig.dendrix.colors // {
            background_opacity = lib.mkForce osConfig.dendrix.opacity.terminal;
            shell = lib.getExe' fishPkg "fish";
          };
        };
      };
    };
}
