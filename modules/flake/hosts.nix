{ config, inputs, ... }:
let
  mkHost = import ../_lib/mkhost.nix { inherit config inputs; };
in
{
  # Host configurations - explicitly defined using mkHost
  flake.nixosConfigurations = {
    winpooter = mkHost {
      hostModule = ../_hosts/winpooter;
      dendrixConfig = {
        hostname = "winpooter";
        inherit (config.identity) userName;
        isWSL = true;
        system = "x86_64-linux";
        stateVersion = "26.05";
        homeStateVersion = "26.05";
      };
      extraModules = [
        inputs.nixos-wsl.nixosModules.default
      ];
    };
    umbreon = mkHost {
      hostModule = ../_hosts/umbreon;
      dendrixConfig = {
        hostname = "umbreon";
        inherit (config.identity) userName;
        hasIntel = true;
        hasNvidia = true;
        hasImpermanence = true;
        keyring.inheritLuksKey = true;
        system = "x86_64-linux";
        stateVersion = "26.11";
        homeStateVersion = "26.11";
      };
      extraModules = [
        inputs.flea.nixosModules.airdrop
      ];
    };
    # qwq = mkHost {
    #   hostModule = ../_hosts/qwq;
    #   dendrixConfig = {
    #     hostname = "qwq";
    #     userName = "qwq";
    #     stateVersion = "26.11";
    #     homeStateVersion = "26.11";
    #   };
    # };
  };
}
