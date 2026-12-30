{
  description = "Nix configuration";

  nixConfig = {
    substituters = [
      "https://cache.nixos.org?priority=40"
      # Seems like local uzbekistan mirror is unreliable for speeds
      # Farovon bor yo'qol
      # "https://cache.xinux.uz?priority=10"
      "https://ell-nixos-config.cachix.org?priority=41"
      "https://nix-community.cachix.org?priority=50"
      "https://numtide.cachix.org?priority=50"
      "https://devenv.cachix.org?priority=50"
      "https://cache.nixos-cuda.org?priority=50"
      "https://cache.flox.dev?priority=50"
      "https://noctalia.cachix.org?priority=50"
      "https://ayugram-desktop.cachix.org?priority=50"
      "https://install.determinate.systems?priority=50"
    ];
    trusted-public-keys = [
                 # "cache.xinux.uz:BXCrtqejFjWzWEB9YuGB7X2MV4ttBur1N8BkwQRdH+0=" "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "ell-nixos-config.cachix.org-1:7MA/IeHeeLTUSLzYWkPCe37NHp/DOUmESe5bry+pit8="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "numtide.cachix.org-1:2ps1kLBUWjxIneOy1Ik6cQjb41X0iXVXeHigGmycPPE="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
      "flox-cache-public-1:7F4OyH7ZCnFhcze3fJdfyXYLQw/aV7GEed86nQ7IsOs="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "ayugram-desktop.cachix.org-1:AZ5EqHrJsAKL5YkZYLPEsb1FdD9QlypUwQ0REcJftgA="
      "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM="
    ];
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  outputs =
    { self, ... }@args:
    let
      inputs = ((import ./.tack) { overrides = args.tackOverrides or { }; }) // {
        inherit self;
      };
    in
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ (inputs.import-tree ./modules) ];
      perSystem =
        { system, ... }:
        {
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
            config = {
              allowUnfree = true;
              android_sdk.accept_license = true;
            };
          };
        };
    };
}
