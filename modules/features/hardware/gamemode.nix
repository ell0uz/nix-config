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

      environment.systemPackages = with pkgs; [
        mangohud
      ];
    };
}
