{
  flake.modules.nixos.niri =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      programs.umbriel = {
        enable = true;
      };
    };
}
