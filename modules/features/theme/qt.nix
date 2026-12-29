{
  flake.modules.nixos.qt =
    { lib, ... }:
    {
      options.dendrix.qt = {
        platformTheme = lib.mkOption {
          type = lib.types.str;
          description = "Home Manager qt.platformTheme.name value.";
        };
        style = lib.mkOption {
          type = lib.types.str;
          description = "Qt widget style name (e.g. Fusion).";
        };
      };

      config = {
        dendrix.qt = lib.mkDefault {
          platformTheme = "qtct";
          style = "Fusion";
        };

        # "qt5ct" is the platform plugin name recognized by both qt5ct and qt6ct
        environment.sessionVariables = {
          QT_QPA_PLATFORMTHEME = "qt5ct";
        };
      };
    };

  flake.modules.homeManager.qt =
    {
      config,
      osConfig,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) (
      let
        c = osConfig.dendrix.colors;
        sem = osConfig.dendrix.colorsSemantic;
        isDark = (osConfig.dendrix.base24Meta.polarity or "dark") == "dark";

        qtHex = hex: "#ff${hex}";
        mkRoleList = roles: lib.concatStringsSep ", " (map qtHex roles);

        b24 = import ../../_lib/dendrix-base24.nix { inherit lib; };
        # BrightText must contrast against Dark/Button; use brightest tone on dark themes
        # and darkest tone on light themes so it is never dark-on-dark.
        brightText = if isDark then c.base07 else c.base00;
        # Text drawn over sem.blue (Highlight/Accent) needs high contrast against blue.
        onAccent = b24.bestInk sem.blue [
          c.base00
          c.base07
        ];

        # QPalette::ColorRole order (indices 0..20 for Qt5; 0..21 for Qt6 with Accent)
        baseActiveRoles = [
          sem.foreground # 0:  WindowText
          c.base01 # 1:  Button
          c.base03 # 2:  Light
          c.base02 # 3:  Midlight
          c.base00 # 4:  Dark
          c.base01 # 5:  Mid
          sem.foreground # 6:  Text
          brightText # 7:  BrightText
          sem.foreground # 8:  ButtonText
          sem.background # 9:  Base
          sem.background # 10: Window
          c.base00 # 11: Shadow
          sem.blue # 12: Highlight
          onAccent # 13: HighlightedText
          sem.blue # 14: Link
          sem.purple # 15: LinkVisited
          c.base01 # 16: AlternateBase
          sem.background # 17: NoRole
          c.base02 # 18: ToolTipBase
          sem.tooltipFg # 19: ToolTipText
          c.base04 # 20: PlaceholderText
        ];

        baseDisabledRoles = [
          c.base03 # 0:  WindowText (muted)
          c.base01 # 1:  Button
          c.base03 # 2:  Light
          c.base02 # 3:  Midlight
          c.base00 # 4:  Dark
          c.base01 # 5:  Mid
          c.base03 # 6:  Text (muted)
          brightText # 7:  BrightText
          c.base03 # 8:  ButtonText (muted)
          sem.background # 9:  Base
          sem.background # 10: Window
          c.base00 # 11: Shadow
          c.base02 # 12: Highlight (muted)
          c.base04 # 13: HighlightedText (muted)
          c.base03 # 14: Link (muted)
          c.base03 # 15: LinkVisited (muted)
          c.base01 # 16: AlternateBase
          sem.background # 17: NoRole
          c.base02 # 18: ToolTipBase
          c.base03 # 19: ToolTipText (muted)
          c.base03 # 20: PlaceholderText
        ];

        qt5Scheme = ''
          [ColorScheme]
          active_colors=${mkRoleList baseActiveRoles}
          disabled_colors=${mkRoleList baseDisabledRoles}
          inactive_colors=${mkRoleList baseActiveRoles}
        '';

        # Qt 6 adds role 21: Accent
        qt6Scheme = ''
          [ColorScheme]
          active_colors=${mkRoleList (baseActiveRoles ++ [ sem.blue ])}
          disabled_colors=${mkRoleList (baseDisabledRoles ++ [ c.base03 ])}
          inactive_colors=${mkRoleList (baseActiveRoles ++ [ sem.blue ])}
        '';

        sansName = osConfig.dendrix.fonts.sansSerif.name;
        sansSize = toString osConfig.dendrix.fonts.sizes.applications;
        monoName = osConfig.dendrix.fonts.monospace.name;
        monoSize = toString osConfig.dendrix.fonts.sizes.terminal;
      in
      {
        qt = {
          enable = true;
          platformTheme.name = osConfig.dendrix.qt.platformTheme;
          style.name = osConfig.dendrix.qt.style;
        };

        home.packages = with pkgs; [
          libsForQt5.qt5ct
          qt6Packages.qt6ct
        ];

        xdg.configFile."qt5ct/colors/dendrix.conf".text = qt5Scheme;
        xdg.configFile."qt6ct/colors/dendrix.conf".text = qt6Scheme;

        xdg.configFile."qt5ct/qt5ct.conf".text = ''
          [Appearance]
          color_scheme_path=${config.xdg.configHome}/qt5ct/colors/dendrix.conf
          custom_palette=true
          icon_theme=${osConfig.dendrix.icons.name}
          standard_dialogs=default
          style=${osConfig.dendrix.qt.style}

          [Fonts]
          fixed="${monoName},${monoSize},-1,5,50,0,0,0,0,0"
          general="${sansName},${sansSize},-1,5,50,0,0,0,0,0"
        '';

        xdg.configFile."qt6ct/qt6ct.conf".text = ''
          [Appearance]
          color_scheme_path=${config.xdg.configHome}/qt6ct/colors/dendrix.conf
          custom_palette=true
          icon_theme=${osConfig.dendrix.icons.name}
          standard_dialogs=default
          style=${osConfig.dendrix.qt.style}

          [Fonts]
          fixed="${monoName},${monoSize},-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
          general="${sansName},${sansSize},-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
        '';
      }
    );
}
