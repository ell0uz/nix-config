{
  flake.modules.homeManager.zellij =
    { osConfig, ... }:
    let
      c = osConfig.dendrix.colors;
    in
    {
      programs.zellij = {
        enable = true;
        enableFishIntegration = false;

        settings = {
          show_startup_tips = false;
          theme = "dendrix";
          themes.dendrix = {
            fg = "#${c.base05}";
            bg = "#${c.base00}";
            black = "#${c.base01}";
            red = "#${c.base08}";
            green = "#${c.base0B}";
            yellow = "#${c.base0A}";
            blue = "#${c.base0D}";
            magenta = "#${c.base0E}";
            cyan = "#${c.base0C}";
            white = "#${c.base07}";
            orange = "#${c.base09}";
          };
        };

        extraConfig = ''
          keybinds {
              pane {
                  bind "h" "Left" { MoveFocus "Left"; }
                  bind "l" "Right" { MoveFocus "Right"; }
                  bind "j" "Down" { MoveFocus "Down"; }
                  bind "k" "Up" { MoveFocus "Up"; }
              }
              resize {
                  bind "h" "Left" { Resize "Increase Left"; }
                  bind "l" "Right" { Resize "Increase Right"; }
                  bind "j" "Down" { Resize "Increase Down"; }
                  bind "k" "Up" { Resize "Increase Up"; }
              }
              tab {
                  bind "h" "Left" { GoToPreviousTab; }
                  bind "l" "Right" { GoToNextTab; }
              }
          }
        '';
      };
    };
}
