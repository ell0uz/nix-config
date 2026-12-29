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
        b24 = import ../../_lib/dendrix-base24.nix { inherit lib; };
        c = osConfig.dendrix.colors;
        sem = osConfig.dendrix.colorsSemantic;
        isDark = osConfig.dendrix.gtk.colorScheme == "dark";
        inkOn =
          bg:
          "#${
            b24.bestInk bg [
              c.base00
              c.base07
            ]
          }";

        gtkCss = ''
          @define-color accent_color #${sem.blue};
          @define-color accent_bg_color #${sem.blue};
          @define-color accent_fg_color ${inkOn sem.blue};

          @define-color destructive_color #${sem.red};
          @define-color destructive_bg_color #${sem.red};
          @define-color destructive_fg_color ${inkOn sem.red};

          @define-color success_color #${sem.green};
          @define-color success_bg_color #${sem.green};
          @define-color success_fg_color ${inkOn sem.green};

          @define-color warning_color #${sem.yellow};
          @define-color warning_bg_color #${sem.yellow};
          @define-color warning_fg_color ${inkOn sem.yellow};

          @define-color error_color #${sem.red};
          @define-color error_bg_color #${sem.red};
          @define-color error_fg_color ${inkOn sem.red};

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

          /* Legacy GTK3 named colors so dialogs, file choosers, and polkit never fall back to white */
          @define-color theme_bg_color #${sem.background};
          @define-color theme_fg_color #${sem.foreground};
          @define-color theme_base_color #${c.base01};
          @define-color theme_text_color #${sem.foreground};
          @define-color theme_selected_bg_color #${sem.blue};
          @define-color theme_selected_fg_color ${inkOn sem.blue};
          @define-color insensitive_bg_color #${sem.background};
          @define-color insensitive_fg_color #${sem.disabledFg};
          @define-color borders #${c.base02};
        '';

        # Libadwaita 1.6+ reads CSS custom properties from :root in addition to @define-color.
        gtk4Css = ''
          ${gtkCss}
          :root {
            --accent-color: #${sem.blue};
            --accent-bg-color: #${sem.blue};
            --accent-fg-color: ${inkOn sem.blue};
            --destructive-color: #${sem.red};
            --destructive-bg-color: #${sem.red};
            --destructive-fg-color: ${inkOn sem.red};
            --success-color: #${sem.green};
            --success-bg-color: #${sem.green};
            --success-fg-color: ${inkOn sem.green};
            --warning-color: #${sem.yellow};
            --warning-bg-color: #${sem.yellow};
            --warning-fg-color: ${inkOn sem.yellow};
            --error-color: #${sem.red};
            --error-bg-color: #${sem.red};
            --error-fg-color: ${inkOn sem.red};
            --window-bg-color: #${sem.background};
            --window-fg-color: #${sem.foreground};
            --view-bg-color: #${c.base01};
            --view-fg-color: #${sem.foreground};
            --headerbar-bg-color: #${c.base01};
            --headerbar-fg-color: #${sem.foreground};
            --headerbar-border-color: #${c.base02};
            --headerbar-shade-color: rgba(0, 0, 0, ${if isDark then "0.36" else "0.12"});
            --sidebar-bg-color: #${c.base01};
            --sidebar-fg-color: #${sem.foreground};
            --sidebar-backdrop-color: #${sem.background};
            --sidebar-border-color: #${c.base02};
            --card-bg-color: #${c.base01};
            --card-fg-color: #${sem.foreground};
            --card-shade-color: rgba(0, 0, 0, ${if isDark then "0.36" else "0.12"});
            --dialog-bg-color: #${c.base01};
            --dialog-fg-color: #${sem.foreground};
            --popover-bg-color: #${c.base02};
            --popover-fg-color: #${sem.foreground};
            --popover-shade-color: rgba(0, 0, 0, ${if isDark then "0.36" else "0.12"});
            --shade-color: rgba(0, 0, 0, ${if isDark then "0.36" else "0.12"});
            --scrollbar-outline-color: #${c.base02};
          }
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
          gtk3 = {
            extraConfig = {
              gtk-application-prefer-dark-theme = isDark;
            };
            extraCss = gtkCss;
          };
          gtk4 = {
            extraConfig = {
              gtk-application-prefer-dark-theme = isDark;
            };
            extraCss = gtk4Css;
          };
        };

        dconf.settings."org/gnome/desktop/interface" = {
          gtk-theme = lib.mkDefault osConfig.dendrix.gtk.name;
          color-scheme = lib.mkDefault (if isDark then "prefer-dark" else "prefer-light");
        };
      }
    );
}
