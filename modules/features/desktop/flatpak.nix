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
            {
              appId = "org.quadrahq.Quadra";
              origin = "flathub";
            }
            {
              appId = "org.freedesktop.Platform.VulkanLayer.MangoHud//26.08";
              origin = "flathub";
            }
            {
              appId = "org.freedesktop.Platform.VulkanLayer.vkBasalt//26.08";
              origin = "flathub";
            }
          ];

          overrides = {
            writeMode = "merge";
            settings =
              let
                robloxPerms = {
                  Context = {
                    filesystems = [
                      "xdg-run/app/com.discordapp.Discord:create"
                      "xdg-run/discord-ipc-0"
                    ];
                    devices = [ "input" ];
                  };
                };
              in
              {
                global = {
                  Environment = {
                    XCURSOR_PATH = "/run/host/user-share/icons:/run/host/share/icons";
                  };
                };
                "org.vinegarhq.Sober" = robloxPerms;
                "org.quadrahq.Quadra" = robloxPerms;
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
