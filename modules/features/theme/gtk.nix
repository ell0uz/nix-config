{
  flake.modules.nixos.gtk =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      polarity = config.dendrix.base24Meta.polarity or "dark";
      isDark = polarity == "dark";
    in
    {
      options.dendrix.gtk = {
        package = lib.mkOption {
          type = lib.types.package;
          description = "GTK theme package.";
        };
        name = lib.mkOption {
          type = lib.types.str;
          description = "GTK theme name.";
        };
        colorScheme = lib.mkOption {
          type = lib.types.enum [
            "dark"
            "light"
          ];
          description = "GTK color scheme polarity.";
        };
      };

      config = {
        dendrix.gtk = lib.mkDefault {
          package = pkgs.adw-gtk3;
          name = if isDark then "adw-gtk3-dark" else "adw-gtk3";
          colorScheme = polarity;
        };
      };
    };

  flake.modules.homeManager.gtk =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) (
      let
        c = osConfig.dendrix.colors;
        sem = osConfig.dendrix.colorsSemantic;
        isDark = osConfig.dendrix.gtk.colorScheme == "dark";

        gtkCss = ''
          @define-color accent_color #${sem.blue};
          @define-color accent_bg_color #${sem.blue};
          @define-color accent_fg_color #${sem.background};

          @define-color destructive_color #${sem.red};
          @define-color destructive_bg_color #${sem.red};
          @define-color destructive_fg_color #${sem.background};

          @define-color success_color #${sem.green};
          @define-color success_bg_color #${sem.green};
          @define-color success_fg_color #${sem.background};

          @define-color warning_color #${sem.yellow};
          @define-color warning_bg_color #${sem.yellow};
          @define-color warning_fg_color #${sem.background};

          @define-color error_color #${sem.red};
          @define-color error_bg_color #${sem.red};
          @define-color error_fg_color #${sem.background};

          @define-color window_bg_color #${sem.background};
          @define-color window_fg_color #${sem.foreground};

          @define-color view_bg_color #${c.base01};
          @define-color view_fg_color #${sem.foreground};

          @define-color headerbar_bg_color #${c.base01};
          @define-color headerbar_fg_color #${sem.foreground};
          @define-color headerbar_border_color #${c.base02};
          @define-color headerbar_shade_color rgba(0, 0, 0, ${if isDark then "0.36" else "0.12"});

          @define-color sidebar_bg_color #${c.base01};
          @define-color sidebar_fg_color #${sem.foreground};
          @define-color sidebar_backdrop_color #${sem.background};
          @define-color sidebar_border_color #${c.base02};

          @define-color card_bg_color #${c.base01};
          @define-color card_fg_color #${sem.foreground};
          @define-color card_shade_color rgba(0, 0, 0, ${if isDark then "0.36" else "0.12"});

          @define-color dialog_bg_color #${c.base01};
          @define-color dialog_fg_color #${sem.foreground};

          @define-color popover_bg_color #${c.base02};
          @define-color popover_fg_color #${sem.foreground};
          @define-color popover_shade_color rgba(0, 0, 0, ${if isDark then "0.36" else "0.12"});

          @define-color shade_color rgba(0, 0, 0, ${if isDark then "0.36" else "0.12"});
          @define-color scrollbar_outline_color #${c.base02};
        '';
      in
      {
        gtk = {
          enable = true;
          colorScheme = osConfig.dendrix.gtk.colorScheme;
          theme = {
            package = osConfig.dendrix.gtk.package;
            name = osConfig.dendrix.gtk.name;
          };
          font = {
            package = osConfig.dendrix.fonts.sansSerif.package;
            name = osConfig.dendrix.fonts.sansSerif.name;
            size = osConfig.dendrix.fonts.sizes.applications;
          };
          gtk3.extraCss = gtkCss;
          gtk4 = {
            extraConfig = {
              gtk-application-prefer-dark-theme = isDark;
            };
            extraCss = gtkCss;
          };
        };

        dconf.settings."org/gnome/desktop/interface" = {
          gtk-theme = lib.mkDefault osConfig.dendrix.gtk.name;
          color-scheme = lib.mkDefault (if isDark then "prefer-dark" else "prefer-light");
        };
      }
    );
}
