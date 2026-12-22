{
  flake.modules.homeManager.kitty =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      kittenBin = lib.getExe' pkgs.kitty "kitten";

      kittySearch = pkgs.linkFarm "kitty-search" [
        {
          name = "search.py";
          path = ./search.py;
        }
        {
          name = "scroll_mark.py";
          path = ./scroll_mark.py;
        }
      ];
    in
    {
      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        programs.kitty = {
          enable = true;

          font = {
            name = "JetBrainsMono Nerd Font";
            size = 11.0;
          };

          settings = {
            background_opacity = 0.82;
            inactive_text_alpha = 0.85;
            cursor_shape = "beam";
            cursor_trail = 1;
            window_margin_width = 21.75;
            confirm_os_window_close = 0;
            allow_remote_control = "socket-only";
            shell = lib.getExe pkgs.fish;
          };

          keybindings = {
            "ctrl+c" = "copy_or_interrupt";
            "ctrl+f" =
              "launch --location=hsplit --allow-remote-control ${kittenBin} ${kittySearch}/search.py @active-kitty-window-id";
            "kitty_mod+f" =
              "launch --location=hsplit --allow-remote-control ${kittenBin} ${kittySearch}/search.py @active-kitty-window-id";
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
      };
    };
}
