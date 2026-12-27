{
  inputs,
  config,
  self,
  ...
}:
let
  flakeConfig = config;
in
{
  flake.wrappers.wlr-which-key =
    {
      config,
      lib,
      pkgs,
      wlib,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      yamlFormat = pkgs.formats.yaml { };
      kittyExe = lib.getExe' self.packages.${system}.kitty "kitty";
      noctaliaExe = lib.getExe' self.packages.${system}.noctalia "noctalia";
      footclientExe = lib.getExe' self.packages.${system}.foot "footclient";
      librewolfExe = lib.getExe' pkgs.librewolf "librewolf";
      ayugramExe =
        lib.getExe' inputs.ayugram-desktop.packages.${pkgs.stdenv.hostPlatform.system}.ayugram-desktop
          "AyuGram";
      fleaExe = lib.getExe' self.packages.${system}.flea "flea";

      # dendrix palette (flake-level), #RRGGBB — wlr-which-key accepts
      # #RRGGBB and #RRGGBBAA; alpha e6 = ~90%.
      c = flakeConfig.dendrix.colors;

      mainConfig = yamlFormat.generate "wlr-which-key-config.yaml" config.settings;

      xdgConfigDir = pkgs.linkFarm "wlr-which-key-menus" (
        lib.mapAttrsToList (menuName: menuSettings: {
          name = "wlr-which-key/${menuName}.yaml";
          path = yamlFormat.generate "wlr-which-key-${menuName}.yaml" menuSettings;
        }) config.extraMenus
      );
    in
    {
      imports = [ wlib.modules.default ];

      options = {
        settings = lib.mkOption {
          inherit (yamlFormat) type;
          default = { };
          description = "Main configuration written to wlr-which-key/config.yaml.";
        };

        extraMenus = lib.mkOption {
          type = lib.types.attrsOf yamlFormat.type;
          default = { };
          description = "Additional named menu configs written to wlr-which-key/<name>.yaml.";
        };
      };

      config = {
        package = lib.mkDefault (
          pkgs.writeShellApplication {
            name = "wlr-which-key";
            text = ''
              has_config=0
              skip_next=0

              for arg in "$@"; do
                if [ "$skip_next" -eq 1 ]; then
                  skip_next=0
                  continue
                fi
                case "$arg" in
                  --initial-keys)
                    skip_next=1
                    ;;
                  -h|--help|-V|--version)
                    exec ${lib.getExe pkgs.wlr-which-key} "$@"
                    ;;
                  -*)
                    ;;
                  *)
                    has_config=1
                    break
                    ;;
                esac
              done

              if [ "$has_config" -eq 1 ]; then
                if [ "$#" -ge 1 ] && [ -f "${xdgConfigDir}/wlr-which-key/$1.yaml" ]; then
                  menu="$1"
                  shift
                  exec ${lib.getExe pkgs.wlr-which-key} "${xdgConfigDir}/wlr-which-key/$menu.yaml" "$@"
                elif [ "$#" -ge 1 ] && [ -f "${xdgConfigDir}/wlr-which-key/$1" ]; then
                  menu="$1"
                  shift
                  exec ${lib.getExe pkgs.wlr-which-key} "${xdgConfigDir}/wlr-which-key/$menu" "$@"
                fi
                exec ${lib.getExe pkgs.wlr-which-key} "$@"
              fi

              exec ${lib.getExe pkgs.wlr-which-key} "${mainConfig}" "$@"
            '';
          }
        );

        settings = {
          font = lib.mkDefault "JetBrainsMono Nerd Font 12";
          background = lib.mkDefault "#${c.base00}e6";
          color = lib.mkDefault "#${c.base05}";
          border = lib.mkDefault "#${c.base0D}";
          separator = lib.mkDefault " ➜ ";
          border_width = lib.mkDefault 2;
          corner_r = lib.mkDefault 15;
          padding = lib.mkDefault 15;
          rows_per_column = lib.mkDefault 5;
          column_padding = lib.mkDefault 25;

          anchor = lib.mkDefault "bottom-right";
          margin_right = lib.mkDefault 0;
          margin_bottom = lib.mkDefault 5;
          margin_left = lib.mkDefault 5;
          margin_top = lib.mkDefault 0;

          inhibit_compositor_keyboard_shortcuts = lib.mkDefault true;
          auto_kbd_layout = lib.mkDefault true;

          menu = lib.mkDefault [
            {
              key = "p";
              desc = "Power";
              submenu = [
                {
                  key = "l";
                  desc = "Lock";
                  cmd = "${noctaliaExe} msg session lock";
                }
                {
                  key = "s";
                  desc = "Suspend";
                  cmd = "${noctaliaExe} msg session lock-and-suspend";
                }
                {
                  key = "m";
                  desc = "Session Menu";
                  cmd = "${noctaliaExe} msg panel-toggle session";
                }
                {
                  key = "r";
                  desc = "Reboot";
                  cmd = "systemctl reboot";
                }
                {
                  key = "o";
                  desc = "Poweroff";
                  cmd = "systemctl poweroff";
                }
              ];
            }
            {
              key = "s";
              desc = "Screenshot";
              submenu = [
                {
                  key = "r";
                  desc = "Region";
                  cmd = "${noctaliaExe} msg screenshot-region";
                }
                {
                  key = "f";
                  desc = "Fullscreen";
                  cmd = "${noctaliaExe} msg screenshot-fullscreen";
                }
              ];
            }
            {
              key = "n";
              desc = "Noctalia";
              submenu = [
                {
                  key = "l";
                  desc = "Launcher";
                  cmd = "${noctaliaExe} msg panel-toggle launcher";
                }
                {
                  key = "c";
                  desc = "Control Center";
                  cmd = "${noctaliaExe} msg panel-toggle control-center";
                }
                {
                  key = "n";
                  desc = "Network Panel";
                  cmd = "${noctaliaExe} msg panel-toggle control-center network";
                }
                {
                  key = "w";
                  desc = "Toggle Wi-Fi";
                  cmd = "${noctaliaExe} msg wifi-toggle";
                }
                {
                  key = "a";
                  desc = "Audio Controls";
                  cmd = "${noctaliaExe} msg panel-toggle control-center audio";
                }
                {
                  key = "b";
                  desc = "Bluetooth Panel";
                  cmd = "${noctaliaExe} msg panel-toggle control-center bluetooth";
                }
                {
                  key = "t";
                  desc = "Toggle Dark/Light";
                  cmd = "${noctaliaExe} msg theme-mode-toggle";
                }
                {
                  key = "p";
                  desc = "Color Picker";
                  cmd = "${noctaliaExe} msg color-pick";
                }
                {
                  key = "x";
                  desc = "Clear Clipboard";
                  cmd = "${noctaliaExe} msg clipboard-clear";
                }
              ];
            }
            {
              key = "w";
              desc = "Wallpapers";
              submenu = [
                {
                  key = "l";
                  desc = "Wallpaper Panel";
                  cmd = "${noctaliaExe} msg panel-toggle wallpaper";
                }
                {
                  key = "n";
                  desc = "Next Wallpaper";
                  cmd = "${noctaliaExe} msg wallpaper-next";
                }
                {
                  key = "p";
                  desc = "Previous Wallpaper";
                  cmd = "${noctaliaExe} msg wallpaper-previous";
                }
                {
                  key = "r";
                  desc = "Random Wallpaper";
                  cmd = "${noctaliaExe} msg wallpaper-random";
                }
                {
                  key = "v";
                  desc = "Video Wallpaper (mpvpaper)";
                  cmd = "${noctaliaExe} msg panel-toggle noctalia/mpvpaper:picker";
                }
              ];
            }
            {
              key = "a";
              desc = "Apps";
              submenu = [
                {
                  key = "t";
                  desc = "Terminal (footclient)";
                  cmd = footclientExe;
                }
                {
                  key = "b";
                  desc = "Browser (LibreWolf)";
                  cmd = librewolfExe;
                }
                {
                  key = "m";
                  desc = "Messages (AyuGram)";
                  cmd = ayugramExe;
                }
                {
                  key = "f";
                  desc = "Files (Flea)";
                  cmd = fleaExe;
                }
                {
                  key = "s";
                  desc = "System Monitor (btop)";
                  cmd = "${footclientExe} -e ${lib.getExe pkgs.btop}";
                }
                {
                  key = "k";
                  desc = "Terminal (Kitty)";
                  cmd = kittyExe;
                }
              ];
            }
          ];
        };
      };
    };

  flake.modules.homeManager.wlr-which-key =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.wlr-which-key
      ];
    };
}
