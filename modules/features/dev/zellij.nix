{
  flake.modules.homeManager.zellij = { config, ... }: {
    programs.zellij = {
      enable = true;
      # Keep false if you handle autostart + fastfetch in your Fish wrapper;
      # set to true if you want HM's built-in autostart instead.
      enableFishIntegration = false;

      settings = {
        theme = "dendrix";
        themes.dendrix = {
          fg = "#${config.dendrix.colors.base05}";
          bg = "#${config.dendrix.colors.base00}";
          black = "#${config.dendrix.colors.base01}";
          red = "#${config.dendrix.colors.base08}";
          green = "#${config.dendrix.colors.base0B}";
          yellow = "#${config.dendrix.colors.base0A}";
          blue = "#${config.dendrix.colors.base0D}";
          magenta = "#${config.dendrix.colors.base0E}";
          cyan = "#${config.dendrix.colors.base0C}";
          white = "#${config.dendrix.colors.base07}";
          orange = "#${config.dendrix.colors.base09}";
        };
      };

      # Appends clean KDL keybinds without clearing Zellij's defaults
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
