{
  flake.modules.homeManager.wlr-which-key =
    {
      config,
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      kittyExe = lib.getExe pkgs.kitty;
      btopExe = lib.getExe pkgs.btop;
      colors = config.lib.stylix.colors.withHashtag;
    in
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.wlr-which-key = {
        enable = true;

        settings = {
          font = lib.mkDefault "${config.stylix.fonts.monospace.name} 12";
          background = lib.mkDefault "${colors.base00}e6";
          color = lib.mkDefault colors.base05;
          border = lib.mkDefault colors.base0D;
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
                  cmd = "noctalia msg session lock";
                }
                {
                  key = "s";
                  desc = "Suspend";
                  cmd = "noctalia msg session lock-and-suspend";
                }
                {
                  key = "m";
                  desc = "Session Menu";
                  cmd = "noctalia msg panel-toggle session";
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
                  cmd = "noctalia msg screenshot-region";
                }
                {
                  key = "f";
                  desc = "Fullscreen";
                  cmd = "noctalia msg screenshot-fullscreen";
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
                  cmd = "noctalia msg panel-toggle launcher";
                }
                {
                  key = "c";
                  desc = "Control Center";
                  cmd = "noctalia msg panel-toggle control-center";
                }
                {
                  key = "a";
                  desc = "Audio Controls";
                  cmd = "noctalia msg panel-toggle control-center audio";
                }
                {
                  key = "x";
                  desc = "Clear Clipboard";
                  cmd = "noctalia msg clipboard-clear";
                }
              ];
            }
            {
              key = "a";
              desc = "Apps";
              submenu = [
                {
                  key = "t";
                  desc = "Terminal (Kitty)";
                  cmd = kittyExe;
                }
                {
                  key = "m";
                  desc = "System Monitor (btop)";
                  cmd = "${kittyExe} -e ${btopExe}";
                }
              ];
            }
          ];
        };
      };
    };
}
