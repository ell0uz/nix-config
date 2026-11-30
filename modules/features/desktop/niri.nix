_: {
  flake.modules.nixos.niri =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      niri-flake.cache.enable = false; # CI already should cover that
      programs.niri = {
        enable = true;
        package = pkgs.niri-stable;
      };
    };
}
