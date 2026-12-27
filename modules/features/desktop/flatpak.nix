{ inputs, ... }:
{
  flake.modules.nixos.flatpak =
    { config, lib, ... }:
    {
      imports = [ inputs.nix-flatpak.nixosModules.nix-flatpak ];

      config = lib.mkIf (!config.dendrix.isWSL) {
        services.flatpak = {
          enable = true;

          # Run weekly auto-updates in the background.
          update = {
            onActivation = true;
            auto = {
              enable = true;
              onCalendar = "weekly";
            };
          };

          packages = [
            # "com.obsproject.Studio"
            # { appId = "com.brave.Browser"; origin = "flathub"; }
            {
              appId = "org.vinegarhq.Sober";
              origin = "flathub";
            }
          ];

          overrides = {
            writeMode = "merge";
            settings = {
              global = {
                Environment = {
                  XCURSOR_PATH = "/run/host/user-share/icons:/run/host/share/icons";
                };
              };
            };
          };
        };

        environment.persistence."/persist" = lib.mkIf config.dendrix.hasImpermanence {
          directories = [ "/var/lib/flatpak" ];
        };
      };
    };

  flake.modules.homeManager.flatpak =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL && osConfig.dendrix.hasImpermanence) {
      # Persist per-app Flatpak user data across impermanent reboots
      home.persistence."/persist" = {
        directories = [ ".var/app" ];
      };
    };
}
