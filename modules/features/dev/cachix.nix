{
  flake.modules.nixos.cachix = { pkgs, ... }: {
    environment.systemPackages = [
      pkgs.cachix
    ];
  };

  flake.modules.homeManager.cachix =
    { osConfig, lib, ... }:
    lib.mkIf osConfig.dendrix.hasImpermanence {
      home.persistence."/persist" = {
        directories = [ ".config/cachix" ];
      };
    };
}
