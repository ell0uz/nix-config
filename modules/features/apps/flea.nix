{ inputs, ... }:
{
  flake.modules.nixos.flea =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      flea = inputs.flea.packages.${pkgs.stdenv.hostPlatform.system}.flea;
    in
    lib.mkIf (!config.dendrix.isWSL) {
      environment.systemPackages = [ flea ];
      environment.pathsToLink = [ "/share/polkit-1/actions" ];
      services.dbus.packages = [ flea ];
      security.polkit.enable = true;
      systemd.packages = [ flea ];

      networking.firewall.interfaces.awdl0 = {
        allowedTCPPorts = [ 8770 ];
        allowedUDPPorts = [ 5353 ];
      };

      environment.etc = {
        "NetworkManager/conf.d/90-flea-airdrop-unmanaged.conf".source =
          "${flea}/lib/NetworkManager/conf.d/90-flea-airdrop-unmanaged.conf";
        "systemd/network/10-flea-awdl0.link".source = "${flea}/lib/systemd/network/10-flea-awdl0.link";
      };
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
          package = inputs.flea.packages.${pkgs.stdenv.hostPlatform.system}.flea;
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
