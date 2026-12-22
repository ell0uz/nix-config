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
    {
      imports = [
        inputs.flea.homeManagerModules.default
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        programs.flea = {
          enable = true;
          portalEnable = true;
          fileManager1Enable = true;
        };

        home.packages = with pkgs; [
          bat
          jq
          p7zip
          unzip
        ];

        xdg.mimeApps = {
          enable = lib.mkDefault true;
          defaultApplications."inode/directory" = lib.mkDefault [ "com.thisisgm.flea.desktop" ];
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
