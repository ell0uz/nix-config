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
      oo7Pam = "${pkgs.oo7-pam}/lib/security/pam_oo7.so";
    in
    {
      config = lib.mkIf (!isWsl) (
        lib.mkMerge [
          {
            assertions = [
              {
                assertion = !inheritLuksKey || isAutologin;
                message = ''
                  dendrix.keyring.inheritLuksKey requires display-manager autologin.
                '';
              }
            ];

            services.oo7.enable = true;

            # GCR prompter + SSH agent backed by the Secret Service (oo7)
            services.gnome.gcr-ssh-agent.enable = true;

            # GUI for inspecting and managing Secret Service (oo7) keyrings
            programs.seahorse.enable = true;

            security.pam.services.login.oo7.enable = true;
          }

          (lib.mkIf (isAutologin && !hasSddm && useLuksKeyInheritance) {
            security.pam.services.login.text = lib.mkBefore loadKeyPamLine;
          })

          (lib.mkIf isSddmAutologin {
            security.pam.services.sddm-autologin.text = lib.mkForce ''
              auth      requisite ${pkgs.linux-pam}/lib/security/pam_nologin.so
              auth      required  ${pkgs.linux-pam}/lib/security/pam_succeed_if.so uid >= ${toString config.services.displayManager.sddm.autoLogin.minimumUid} quiet
              ${lib.optionalString useLuksKeyInheritance loadKeyPamLine}
              auth      optional  ${oo7Pam}
              auth      required  pam_permit.so
              account   include   sddm
              password  include   sddm
              password  optional  ${oo7Pam}
              session   include   sddm
              session   optional  ${oo7Pam} auto_start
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
            directory = ".local/share/keyrings";
            mode = "0700";
          }
        ];
      };
    };
}
