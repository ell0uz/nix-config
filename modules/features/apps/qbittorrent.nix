{
  flake.modules.homeManager.qbittorrent =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      # Qt torrent client; inherits the dendrix palette automatically via qt5ct/qt6ct.
      home.packages = [ pkgs.qbittorrent ];

      xdg.mimeApps = {
        enable = lib.mkDefault true;
        defaultApplications = {
          "x-scheme-handler/magnet" = lib.mkDefault [ "org.qbittorrent.qBittorrent.desktop" ];
          "application/x-bittorrent" = lib.mkDefault [ "org.qbittorrent.qBittorrent.desktop" ];
        };
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".config/qBittorrent"
          ".local/share/qBittorrent"
        ];
      };
    };
}
