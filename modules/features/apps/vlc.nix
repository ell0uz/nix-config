{
  flake.modules.homeManager.vlc =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) (
      let
        c = osConfig.dendrix.colors;
        toVlcColor = hex: toString (lib.fromHexString hex);
        sansName = osConfig.dendrix.fonts.sansSerif.name;
      in
      {
        home.packages = [ pkgs.vlc ];

        # VLC uses Qt5 and inherits your dendrix palette automatically via
        # QT_QPA_PLATFORMTHEME=qt5ct + ~/.config/qt5ct/colors/dendrix.conf.
        # vlcrc handles fonts, subtitle/OSD colors, hardware decoding, and startup behavior.
        xdg.configFile."vlc/vlcrc" = {
          force = true;
          text = ''
            [qt]
            qt-privacy-ask=0
            metadata-network-access=0
            qt-continue=1
            qt-autosave-volume=1

            [freetype]
            freetype-font=${sansName}
            freetype-color=${toVlcColor c.base05}
            freetype-outline-color=${toVlcColor c.base00}
            freetype-background-color=${toVlcColor c.base00}
            freetype-background-opacity=0

            [avcodec]
            avcodec-hw=any

            [core]
            one-instance-when-started-from-file=1
          '';
        };

        xdg.mimeApps = {
          enable = lib.mkDefault true;
          defaultApplications = {
            "video/mp4" = lib.mkDefault [ "vlc.desktop" ];
            "video/x-matroska" = lib.mkDefault [ "vlc.desktop" ];
            "video/webm" = lib.mkDefault [ "vlc.desktop" ];
            "video/quicktime" = lib.mkDefault [ "vlc.desktop" ];
            "video/x-msvideo" = lib.mkDefault [ "vlc.desktop" ];
          };
        };

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [ ".local/share/vlc" ];
        };
      }
    );
}
