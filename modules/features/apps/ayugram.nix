{ inputs, ... }: {
  flake.modules.homeManager.ayugram =
    {
      lib,
      osConfig,
      ...
    }:
    let
      c = osConfig.dendrix.colors;
      # Plain text colors.tdesktop-theme works directly without zipping if there's no wallpaper
      themeFile = ''
        windowBg: #${c.base00};
        windowFg: #${c.base05};
        windowBgOver: #${c.base01};
        windowBgRipple: #${c.base02};
        windowFgOver: #${c.base05};
        windowSubTextFg: #${c.base04};
        windowSubTextFgOver: #${c.base05};
        windowBoldFg: #${c.base06};
        windowBoldFgOver: #${c.base06};
        windowBgActive: #${c.base0D};
        windowFgActive: #${c.base00};
        windowActiveTextFg: #${c.base0D};
        activeButtonBg: #${c.base0D};
        activeButtonBgOver: #${c.base0C};
        activeButtonFg: #${c.base00};
        menuBg: #${c.base01};
        menuBgOver: #${c.base02};
        dialogsBg: #${c.base00};
        dialogsBgOver: #${c.base01};
        dialogsBgActive: #${c.base02};
        dialogsNameFg: #${c.base05};
        dialogsNameFgActive: #${c.base06};
        dialogsTextFg: #${c.base04};
        dialogsTextFgActive: #${c.base05};
        dialogsDateFg: #${c.base03};
        dialogsDateFgActive: #${c.base04};
        dialogsUnreadBg: #${c.base0D};
        dialogsUnreadFg: #${c.base00};
        historyComposeAreaBg: #${c.base01};
        historyComposeAreaFg: #${c.base05};
        msgInBg: #${c.base01};
        msgInBgSelected: #${c.base02};
        msgOutBg: #${c.base02};
        msgOutBgSelected: #${c.base03};
        historyTextInFg: #${c.base05};
        historyTextOutFg: #${c.base05};
        msgInDateFg: #${c.base04};
        msgOutDateFg: #${c.base04};
        msgInMonoFg: #${c.base0B};
        msgOutMonoFg: #${c.base0B};
        activeLineFg: #${c.base0D};
        activeLineFgError: #${c.base08};
      '';
    in
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = [
        inputs.ayugram-desktop.packages.${osConfig.dendrix.system}.ayugram-desktop
      ];

      home.file.".config/ayugram/dendrix.tdesktop-theme".text = themeFile;

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".local/share/AyuGramDesktop" ];
      };
    };
}
