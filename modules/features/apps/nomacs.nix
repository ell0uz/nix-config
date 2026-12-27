{
  flake.modules.homeManager.nomacs =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      # Qt image viewer with crop, arbitrary rotation, resize, and color adjustments.
      # Inherits the dendrix palette automatically via qt5ct/qt6ct.
      home.packages = [ pkgs.nomacs ];

      xdg.mimeApps = {
        enable = lib.mkDefault true;
        defaultApplications = {
          "image/png" = lib.mkDefault [ "org.nomacs.ImageLounge.desktop" ];
          "image/jpeg" = lib.mkDefault [ "org.nomacs.ImageLounge.desktop" ];
          "image/webp" = lib.mkDefault [ "org.nomacs.ImageLounge.desktop" ];
          "image/gif" = lib.mkDefault [ "org.nomacs.ImageLounge.desktop" ];
          "image/bmp" = lib.mkDefault [ "org.nomacs.ImageLounge.desktop" ];
        };
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".config/nomacs" ];
      };
    };
}
