{
  flake.modules.nixos.power =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      # This will save you money and possibly your life:
      services = {
        thermald.enable = true;

        logind = {
          settings = {
            Login = {
              HandleLidSwitch = "suspend-then-hibernate";
              HandleLidSwitchDocked = "lock";
              HandlePowerKey = "suspend";
              HandleSuspendKey = "suspend-then-hibernate";
            };
          };
        };

        power-profiles-daemon.enable = false;

        tlp = {
          enable = true;
          pd.enable = true;
          # TODO: Define settings here
        };

        # Dbus Service providing historical battery stats, access to external device batteries... etc.
        upower.enable = true;
      };

      systemd.sleep.settings.Sleep = {
        HibernateDelaySec = "1h";
      };

      environment.persistence."/persist" = lib.mkIf config.dendrix.hasImpermanence {
        directories = [ "/var/lib/upower" ];
      };
    };
}
