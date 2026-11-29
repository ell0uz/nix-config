{ inputs, ... }: {
  flake.modules.nixos.kernel =
    { config, lib, ... }:
    lib.mkIf (config.dendrix.hostname == "umbreon") {
      nixpkgs.overlays = [ inputs.self.overlays.aorus-laptop ];
      boot.extraModulePackages = [ config.boot.kernelPackages.aorus-laptop ];
      boot.kernelModules = [ "aorus-laptop" ];
    };
}
