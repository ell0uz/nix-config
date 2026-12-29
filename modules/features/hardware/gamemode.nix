{
  flake.modules.nixos.gamemode =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      programs.gamemode = {
        enable = true;
        enableRenice = true;
        settings = {
          general = {
            renice = 10;
            softrealtime = "auto";
            inhibit_screensaver = 1;
          };
        };
      };

      users.users.${config.dendrix.userName}.extraGroups = [ "gamemode" ];

      environment.systemPackages = with pkgs; [
        mangohud
        goverlay
        vkbasalt
        vulkan-tools
        mesa-demos
        libva-utils
        lsfg-vk
      ];
    };

  flake.modules.homeManager.gamemode =
    {
      osConfig,
      lib,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL && osConfig.dendrix.hasImpermanence) {
      # Persist overlay configs rather than managing them as read-only HM symlinks
      # so GOverlay can save changes interactively.
      home.persistence."/persist" = {
        directories = [
          ".config/MangoHud"
          ".config/goverlay"
          ".config/vkBasalt"
        ];
      };
    };
}
