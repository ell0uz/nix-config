{ inputs, ... }:
{
  flake.modules.nixos.flea =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      # Route XDG file chooser requests to Flea (AirDrop itself is imported on
      # non-WSL hosts via inputs.flea.nixosModules.airdrop in modules/flake/hosts.nix).
      xdg.portal = {
        enable = lib.mkDefault true;
        config.common."org.freedesktop.impl.portal.FileChooser" = lib.mkDefault [ "flea" ];
      };
    };

  flake.modules.homeManager.flea =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      fleaPkg = inputs.flea.packages.${pkgs.stdenv.hostPlatform.system}.flea.override {
        installDesktopServices = false;
      };
    in
    {
      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        home.packages = [
          fleaPkg
          pkgs.bat
          pkgs.jq
          pkgs.p7zip
          pkgs.unzip
        ];

        xdg = {
          dataFile = {
            "xdg-desktop-portal/portals/flea.portal".source = "${fleaPkg}/share/flea/services/flea.portal";
            "dbus-1/services/org.freedesktop.impl.portal.desktop.flea.service".source =
              "${fleaPkg}/share/flea/services/org.freedesktop.impl.portal.desktop.flea.service";
            "dbus-1/services/com.thisisgm.flea.FileManager1.service".source =
              "${fleaPkg}/share/flea/services/com.thisisgm.flea.FileManager1.service";
          };

          mimeApps = {
            enable = lib.mkDefault true;
            defaultApplications."inode/directory" = lib.mkDefault [ "com.thisisgm.flea.desktop" ];
          };
        };

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".local/share/flea"
            ".local/state/flea"
            ".config/flea/plugins"
          ];
        };
      };
    };
}
