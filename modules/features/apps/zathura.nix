{
  flake.modules.homeManager.zathura =
    {
      lib,
      osConfig,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) (
      let
        c = osConfig.dendrix.colors;
        h = slot: "#${c.${slot}}";
      in
      {
        programs.zathura = {
          enable = true;
          options = {
            selection-clipboard = "clipboard";
            font = "${osConfig.dendrix.fonts.monospace.name} ${toString osConfig.dendrix.fonts.sizes.applications}";
            adjust-open = "best-fit";
            window-title-basename = true;
            statusbar-home-tilde = true;

            # Dendrix base24 colors
            default-bg = h "base00";
            default-fg = h "base05";
            statusbar-bg = h "base01";
            statusbar-fg = h "base05";
            inputbar-bg = h "base00";
            inputbar-fg = h "base05";
            notification-bg = h "base01";
            notification-fg = h "base05";
            notification-error-bg = h "base08";
            notification-error-fg = h "base00";
            notification-warning-bg = h "base0A";
            notification-warning-fg = h "base00";
            highlight-color = h "base0A";
            highlight-active-color = h "base0D";
            completion-bg = h "base01";
            completion-fg = h "base05";
            completion-highlight-bg = h "base02";
            completion-highlight-fg = h "base06";
            completion-group-bg = h "base00";
            completion-group-fg = h "base0D";
            index-bg = h "base00";
            index-fg = h "base05";
            index-active-bg = h "base02";
            index-active-fg = h "base06";
            render-loading-bg = h "base00";
            render-loading-fg = h "base05";
            recolor-lightcolor = h "base00";
            recolor-darkcolor = h "base05";
            recolor-keephue = true;
          };
        };

        xdg.mimeApps = {
          enable = lib.mkDefault true;
          defaultApplications."application/pdf" = lib.mkDefault [ "org.pwmt.zathura.desktop" ];
          associations.added."application/pdf" = [ "org.pwmt.zathura.desktop" ];
        };

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [ ".local/share/zathura" ];
        };
      }
    );
}
