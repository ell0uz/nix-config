# Shared Nix configuration aspect
{ config, lib, ... }:
let
  inherit (config.identity) cachix;
  flakeConfig = config;
in
{
  flake.modules.nixos.nix-settings =
    { config, pkgs, ... }:
    let
      nixosConfigShim = pkgs.writeText "nixos-config-shim.nix" ''
        let
          flake = builtins.getFlake "github:${flakeConfig.identity.git.name}/nix-config";
          host = flake.nixosConfigurations.${config.networking.hostName};
        in
        {
          config = host.config;
        }
      '';
    in
    {
      nix = {
        settings = {
          substituters = [
            "https://cache.nixos.org?priority=40"
            # Seems like local uzbekistan mirror is unreliable for speeds
            # Farovon bor yo'qol
            "https://cache.xinux.uz?priority=30"
            "https://nix-community.cachix.org?priority=50"
            "https://numtide.cachix.org?priority=50"
            "https://devenv.cachix.org?priority=50"
            "https://cache.nixos-cuda.org?priority=50"
            "https://cache.flox.dev?priority=50"
            "https://noctalia.cachix.org?priority=50"
            "https://ayugram-desktop.cachix.org?priority=50"
            "https://install.determinate.systems?priority=50"
          ]
          ++ lib.optional (cachix != null) "https://${cachix.name}.cachix.org?priority=41";
          trusted-public-keys = [
            "cache.xinux.uz:BXCrtqejFjWzWEB9YuGB7X2MV4ttBur1N8BkwQRdH+0="
            "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
            "numtide.cachix.org-1:2ps1kLBUWjxIneOy1Ik6cQjb41X0iXVXeHigGmycPPE="
            "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
            "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
            "flox-cache-public-1:7F4OyH7ZCnFhcze3fJdfyXYLQw/aV7GEed86nQ7IsOs="
            "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
            "ayugram-desktop.cachix.org-1:AZ5EqHrJsAKL5YkZYLPEsb1FdD9QlypUwQ0REcJftgA="
            "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM="
          ]
          ++ lib.optional (cachix != null) cachix.publicKey;
          experimental-features = [
            "nix-command"
            "flakes"
            "provenance"
            "ca-derivations"
          ];

          trusted-users = [
            "${config.dendrix.userName}"
          ];

          eval-cores = 0;
          max-jobs = "auto";
          cores = 0;

          lazy-trees = true;
        };

        extraOptions = ''
          !include ${config.sops.secrets.nix-access-token.path}
        '';

        nixPath = [
          "nixpkgs=${pkgs.path}"
          "nixos-config=${nixosConfigShim}"
        ];

        gc = {
          automatic = true;
          dates = "weekly";
          options = "--delete-older-than 14d";
          persistent = true; # Runs on next boot if your machine was off during the scheduled time
        };

        optimise = {
          automatic = true;
          dates = [ "weekly" ];
        };

        registry.nixpkgs.to = {
          type = "path";
          path = "${pkgs.path}";
        };
      };

      # Opt out of all Determinate Nix telemetry
      environment.sessionVariables.DETSYS_IDS_TELEMETRY = "disabled";

      nixpkgs.config.allowUnfree = true;
    };
  flake.modules.homeManager.nix-settings = { lib, osConfig, ... }: {
    home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
      directories = [
        ".cache/nix"
        ".local/share/nix"
      ];
    };
  };
}
