{ inputs, ... }: {
  flake.modules.nixos.discord =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      nixpkgs.config.allowUnfreePackages = [ "discord" ];
    };
  flake.modules.homeManager.discord =
    { osConfig, lib, ... }:
    {
      imports = [
        inputs.nixcord.homeModules.nixcord
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".local/share/discord-phoenix"
          ];
        };

        programs.nixcord = {
          enable = true;
          discord.enable = false;
          discord.phoenix = {
            enable = true;
            sunbird = {
              enable = true;
              config.plugins = {
                call-timer.enable = true;
                anonymise-file-names.enable = true;
                bigger-stream-preview.enable = true;
                blur-nsfw.enable = true;
                clear-urls.enable = true;
                dearrow.enable = true;
                desktop-themes.enable = true;
                disable-call-idle.enable = true;
                fakenitro.enable = true;
                favorite-anything.enable = true;
                fix-embeds.enable = true;
                font-changer.enable = true;
                global-badges.enable = true;
                hide-composer-buttons.enable = true;
                gif-provider-switcher.enable = true;
                member-count.enable = true;
                message-latency.enable = true;
                message-logger.enable = true;
                native-titlebar.enable = true;
                no-ads.enable = true;
                no-f1.enable = true;
                no-telemetry.enable = true;
                quick-delete.enable = true;
                platform-indicators.enable = true;
                permissions-viewer.enable = true;
                relationship-notifier.enable = true;
                scroll-speed-fix.enable = true;
                show-me-your-name.enable = true;
                show-timeout-duration.enable = true;
                spotify-tweaks.enable = true;
                view-icons.enable = true;
                valid-user.enable = true;
                translate.enable = true;
                stream-codec-selector.enable = true;
                voice-indicator.enable = true;
                more-quick-reactions.enable = true;
              };
            };
          };
        };
      };
    };
}
