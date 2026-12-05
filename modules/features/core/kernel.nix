{
  flake.modules.nixos.kernel =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      # Kernel configuration set here
      boot = {
        kernelPackages = pkgs.linuxPackages_latest;
        # Build acpi_call against your exact configured kernel and load it at boot
        extraModulePackages = with config.boot.kernelPackages; [
          acpi_call
        ];
        kernelModules = [ "acpi_call" ];
      };
    };
}
