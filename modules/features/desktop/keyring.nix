{
  flake.modules.nixos.keyring =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      isAutologin = config.services.displayManager.autoLogin.enable or false;
      hasSddm = config.services.displayManager.sddm.enable or false;
      useLuksKeyInherit = isAutologin;
      targetPamService =
        if hasSddm && isAutologin then
          "sddm-autologin"
        else if hasSddm then
          "sddm"
        else
          "login";
      includedAuthService =
        if targetPamService == "sddm-autologin" then "sddm" else targetPamService;
    in
    lib.mkIf (!config.dendrix.isWSL) {
      environment.systemPackages = with pkgs.kdePackages; [
        kwallet
        kwallet-pam
        kwalletmanager
      ];

      services.dbus.packages = with pkgs.kdePackages; [
        kwallet
      ];

      systemd.services.display-manager.serviceConfig.KeyringMode = lib.mkIf (
        hasSddm && useLuksKeyInherit
      ) "inherit";

      security.pam.services.${targetPamService} = {
        kwallet = {
          enable = true;
          forceRun = isAutologin;
          package = pkgs.kdePackages.kwallet-pam;
        };
        text = lib.mkIf useLuksKeyInherit (
          lib.mkBefore ''
            auth optional ${config.systemd.package}/lib/security/pam_systemd_loadkey.so
            auth include ${includedAuthService}
          ''
        );
      };
    };

  flake.modules.homeManager.keyring =
    { osConfig, lib, ... }:
    let
      isDesktop = !(osConfig.dendrix.isWSL or false);
    in
    lib.mkIf isDesktop {
      home.persistence."/persist" = {
        directories = [
          {
            directory = ".local/share/kwalletd";
            mode = "0700";
          }
          {
            directory = ".config/kwalletrc";
            mode = "0700";
          }
        ];
      };
    };
}