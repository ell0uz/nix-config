# Shared Nix configuration aspect
{
  flake.modules.nixos.nix-settings = { config, ... }: {
    nix = {
      settings = {
        substituters = [
          "https://nixos.org"
          "https://cachix.org"
          # Local Uzbekistan mirror (lower priority fallback)
          "https://xinux.uz"
          "https://cachix.org"
          "https://cachix.org"
          "https://cachix.org"
          "https://nixos-cuda.org"
          "https://flox.dev"
          "https://cachix.org"
        ];
        trusted-public-keys = [
          "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
          "ell-nixos-config.cachix.org-1:7MA/IeHeeLTUSLzYWkPCe37NHp/DOUmESe5bry+pit8="
          "cache.xinux.uz:BXCrtqejFjWzWEB9YuGB7X2MV4ttBur1N8BkwQRdH+0="
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          "numtide.cachix.org-1:2ps1kLBUWjxIneOy1Ik6cQjb41X0iXVXeHigGmycPPE="
          "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
          "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
          "flox-cache-public-1:7F4OyH7ZCnFhcze3fJdfyXYLQw/aV7GEed86nQ7IsOs="
          "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        ];
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        trusted-users = [
          "root"
          "${config.dendrix.userName}"
        ];

        # Determinate Nix parallel eval & telemetry opt-out
        eval-cores = 0;
        diagnostic-endpoint = "";

        max-jobs = "auto";
        cores = 0;
      };

      extraOptions = ''
        !include ${config.age.secrets.nix-access-token.path}
      '';
    };
    environment.sessionVariables.DETSYS_IDS_TELEMETRY = "disabled";
    nixpkgs.config.allowUnfree = true;
  };
}
