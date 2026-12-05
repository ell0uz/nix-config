{ inputs, ... }:
{
  flake.modules.nixos.aorus-modules =
    { config, lib, ... }:
    {
      imports = [
        inputs.self.nixosModules.aorus-mux
      ];

      config = lib.mkMerge [
        {
          nixpkgs.overlays = [
            inputs.self.overlays.aorus-laptop
            inputs.self.overlays.opengigabyte
          ];
        }

        (lib.mkIf (config.dendrix.hostname == "umbreon") {
          hardware.aorus-mux.enable = true;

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
        })
      ];
    };
}
