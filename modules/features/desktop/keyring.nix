_: {
  flake.modules.nixos.keyring =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      isWsl = config.dendrix.isWSL or false;
      isAutologin = config.services.displayManager.autoLogin.enable or false;
      hasSddm = config.services.displayManager.sddm.enable or false;
      inheritLuksKey = config.dendrix.keyring.inheritLuksKey or false;
      useLuksKeyInheritance = isAutologin && inheritLuksKey;
      isSddmAutologin = hasSddm && isAutologin;

      loadKeyPamLine = ''
        auth optional ${config.systemd.package}/lib/security/pam_systemd_loadkey.so
      '';
    in
    {
      config = lib.mkIf (!isWsl) (
        lib.mkMerge [
          {
            assertions = [
              {
                assertion =
                  !inheritLuksKey
                  || (isAutologin && config.boot.initrd.systemd.enable);
                message = ''
                  dendrix.keyring.inheritLuksKey requires display-manager autologin
                  and boot.initrd.systemd.enable.
                '';
              }
            ];

            environment.systemPackages = with pkgs.kdePackages; [
              kwallet
              kwallet-pam
              kwalletmanager
            ];

            services.dbus.packages = with pkgs.kdePackages; [
              kwallet
            ];

            security.pam.services.login.kwallet = {
              enable = true;
              package = pkgs.kdePackages.kwallet-pam;
              forceRun = isAutologin && !hasSddm;
            };
          }

          (lib.mkIf (isAutologin && !hasSddm && useLuksKeyInheritance) {
            security.pam.services.login.text = lib.mkBefore loadKeyPamLine;
          })

          (lib.mkIf isSddmAutologin {
            security.pam.services.sddm-autologin.text = lib.mkForce ''
              auth      requisite ${pkgs.linux-pam}/lib/security/pam_nologin.so
              auth      required  ${pkgs.linux-pam}/lib/security/pam_succeed_if.so uid >= ${toString config.services.displayManager.sddm.autoLogin.minimumUid} quiet
              ${lib.optionalString useLuksKeyInheritance loadKeyPamLine}
              auth      optional  ${pkgs.kdePackages.kwallet-pam}/lib/security/pam_kwallet5.so
              auth      required  pam_permit.so
              account   include   sddm
              password  include   sddm
              session   include   sddm
            '';
          })

          (lib.mkIf useLuksKeyInheritance {
            systemd.services.display-manager.serviceConfig.KeyringMode = "inherit";
          })
        ]
      );
    };

  flake.modules.homeManager.keyring =
    { osConfig, lib, ... }:
    lib.mkIf osConfig.dendrix.hasImpermanence {
      home.persistence."/persist" = {
        directories = [
          {
            directory = ".local/share/kwalletd";
            mode = "0700";
          }
        ];

        files = [
          ".config/kwalletrc"
        ];
      };
    };
}
