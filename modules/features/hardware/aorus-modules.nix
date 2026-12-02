{ inputs, ... }: {
  flake.modules.nixos.aorus-modules =
    { config, lib, ... }:
    lib.mkIf (config.dendrix.hostname == "umbreon") {
      nixpkgs.overlays = [
        inputs.self.overlays.aorus-laptop
        inputs.self.overlays.opengigabyte
      ];
      boot = {
        extraModulePackages = [
          config.boot.kernelPackages.aorus-laptop
          config.boot.kernelPackages.opengigabyte
        ];
        kernelModules = [
          "aorus-laptop"
          "gigabytekbd"
        ];
        blacklistedKernelModules = [ "asus_wmi" ];
      };
      services.udev.packages = [
        config.boot.kernelPackages.opengigabyte
      ];
    };
}
