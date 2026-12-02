{
  flake.modules.nixos.boot =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      boot = {
        plymouth = {
          enable = true;
        };
        kernelParams = [
          "quiet"
          "rd.udev.log_level=3"
          "rd.systemd.show_status=auto"
          "plymouth.use-simpledrm"
        ];
        loader = {
          grub = {
            enable = true;
            device = "nodev"; # "nodev" is used for UEFI
            efiSupport = true;
            enableCryptodisk = true;
            useOSProber = true;
          };
          timeout = 2;
          efi.canTouchEfiVariables = true;
        };
        consoleLogLevel = 3;
      };
      hardware.cpu.intel.updateMicrocode = lib.mkIf config.dendrix.hasIntel true;
    };
}
