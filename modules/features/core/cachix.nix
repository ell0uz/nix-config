{
  flake.modules.nixos.cachix = { pkgs, ... }: {
    environment.systemPackages = [
      pkgs.cachix
    ];
  };

  flake.modules.homeManager.cachix =
    { osConfig, lib, ... }:
    lib.mkIf (osConfig.dendrix.hasImpermanence && !osConfig.dendrix.isWSL) {
      home.persistence."/persist" = {
        directories = [ ".config/cachix" ];
      };
    };
}
