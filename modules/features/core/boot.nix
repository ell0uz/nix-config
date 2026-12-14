{
  flake.modules.nixos.boot =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      environment = {
        systemPackages = [ pkgs.sbctl ];

        persistence."/persist" = lib.mkIf config.dendrix.hasImpermanence {
          directories = [
            {
              directory = "/var/lib/sbctl";
              user = "root";
              group = "root";
              mode = "0700";
            }
          ];
        };
      };

      boot = {
        initrd.luks.timeout = 60;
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
          limine = {
            enable = true;
            efiSupport = true;
            maxGenerations = 10;
            enrollConfig = true;
            panicOnChecksumMismatch = true;
            # Flip to `true` AFTER creating and enrolling keys
            secureBoot.enable = lib.mkDefault false;
          };
          timeout = 2;
          efi.canTouchEfiVariables = true;
        };
        consoleLogLevel = 3;
      };
      hardware.cpu.intel.updateMicrocode = lib.mkIf config.dendrix.hasIntel true;
    };
}
