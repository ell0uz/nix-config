{
  flake.modules.nixos.gamemode =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      programs.gamemode.enable = true;

      environment.systemPackages = with pkgs; [
        mangohud
      ];
    };
}
