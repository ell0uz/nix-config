{ inputs, ... }: {
  flake.modules.homeManager.ayugram =
    {
      lib,
      osConfig,
      ...
    }:
    let
      c = osConfig.dendrix.colors;
      base24 = inputs.self.lib.base24 or null; # optional: wire your helper if exposed

      # Fallback contrast helper if your module doesn't import dendrix.base24 directly.
      hexLum =
        hex:
        let
          h = lib.toUpper (lib.removePrefix "#" hex);
          r = (lib.fromHexString (lib.substring 0 2 h)) / 255.0;
          g = (lib.fromHexString (lib.substring 2 2 h)) / 255.0;
          b = (lib.fromHexString (lib.substring 4 2 h)) / 255.0;
        in
        0.299 * r + 0.587 * g + 0.114 * b;

      pickInk =
        bgHex: darkHex: lightHex:
        if (base24 != null) then
          "#${
            base24.bestInk bgHex [
              darkHex
              lightHex
            ]
          }"
        else if hexLum bgHex < 0.55 then
          "#${lightHex}"
        else
          "#${darkHex}";

      bgDark = c.base10 or c.base00;
      accent = c.base0D;
      accentHover = c.base0C;
      accentInk = pickInk accent c.base00 c.base07;
      tooltipBg = c.base02;
      tooltipInk = pickInk tooltipBg c.base00 c.base07;

      # Plain text colors.tdesktop-theme works directly without zipping if there's no wallpaper
      themeFile = ''
        windowBg: #${c.base00};
        windowFg: #${c.base05};
        windowBgOver: #${c.base01};
        windowBgRipple: #${c.base02};
        windowFgOver: #${c.base06};
        windowSubTextFg: #${c.base04};
        windowSubTextFgOver: #${c.base05};
        windowBoldFg: #${c.base06};
        windowBoldFgOver: #${c.base07};
        windowBgActive: #${accent};
        windowFgActive: ${accentInk};
        windowActiveTextFg: #${accent};
        windowShadowFg: #${bgDark};
        windowShadowFgFallback: #${bgDark};
        activeButtonBg: #${accent};
        activeButtonBgOver: #${accentHover};
        activeButtonFg: ${accentInk};
        menuBg: #${c.base01};
        menuBgOver: #${c.base02};
        menuFg: #${c.base05};
        menuFgDisabled: #${c.base04};
        tooltipBg: #${tooltipBg};
        tooltipFg: ${tooltipInk};
        tooltipBorderFg: #${c.base03};
        dialogsBg: #${c.base00};
        dialogsBgOver: #${c.base01};
        dialogsBgActive: #${c.base02};
        dialogsNameFg: #${c.base06};
        dialogsNameFgActive: #${c.base07};
        dialogsTextFg: #${c.base04};
        dialogsTextFgActive: #${c.base05};
        dialogsDateFg: #${c.base04};
        dialogsDateFgActive: #${c.base05};
        dialogsUnreadBg: #${accent};
        dialogsUnreadFg: ${accentInk};
        historyComposeAreaBg: #${c.base01};
        historyComposeAreaFg: #${c.base05};
        msgInBg: #${c.base01};
        msgInBgSelected: #${c.base02};
        msgOutBg: #${c.base02};
        msgOutBgSelected: #${c.base02};
        historyTextInFg: #${c.base05};
        historyTextOutFg: #${c.base06};
        msgInDateFg: #${c.base04};
        msgOutDateFg: #${c.base05};
        msgInMonoFg: #${c.base0B};
        msgOutMonoFg: #${c.base0B};
        activeLineFg: #${accent};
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
