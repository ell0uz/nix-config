{ inputs, ... }: {
  flake.modules.nixos.skwd-wall =
    {
      lib,
      config,
      pkgs,
      ...
    }:
    let
      sleepTargets = [
        "suspend.target"
        "hibernate.target"
        "hybrid-sleep.target"
        "suspend-then-hibernate.target"
      ];
    in
    {
      imports = [ inputs.skwd-wall.nixosModules.default ];
      config = lib.mkIf (!config.dendrix.isWSL) {
        services.skwd-deck.enable = true;

        # Workaround for skwd-walld (1.0.0-beta.29) failing to respawn
        # skwd-wall-still when eDP-1 is recreated during suspend/resume hotplug.
        systemd.services.skwd-walld-resume = {
          description = "Restart skwd-walld after sleep so wallpaper is restored";
          wantedBy = sleepTargets;
          after = sleepTargets;
          serviceConfig = {
            Type = "oneshot";
            ExecStart = pkgs.writeShellScript "skwd-walld-resume" ''
              ${pkgs.coreutils}/bin/sleep 2
              ${pkgs.systemd}/bin/systemctl --machine=${config.dendrix.userName}@.host --user try-restart skwd-walld.service || true
            '';
          };
        };
      };
    };
  flake.modules.homeManager.skwd-wall =
    { lib, osConfig, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL && osConfig.dendrix.hasImpermanence) {
      home.persistence."/persist" = {
        directories = [
          ".config/skwd-wall-v2"
          ".local/share/skwd-wall-v2"
          ".cache/skwd-wall-v2"
        ];
      };
    };
}
