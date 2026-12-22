{
  flake.modules.nixos.boot =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      plymouth = lib.getExe' config.boot.plymouth.package "plymouth";
      unlockedStatus = "update --status=nick-unlocked";
      timeout = lib.getExe' pkgs.coreutils "timeout";
      theme = pkgs.callPackage ./plymouth/_theme.nix {
        # TODO: Change later
        colors = [
          "1a1a1a" # 0  black        (background)
          "4d4d4d" # 1  red
          "666666" # 2  green        (accent)
          "737373" # 3  yellow
          "595959" # 4  blue
          "6b6b6b" # 5  magenta
          "7a7a7a" # 6  cyan
          "d9d9d9" # 7  white        (foreground)
          "404040" # 8  bright black (surface)
          "8c8c8c" # 9  bright red
          "999999" # 10 bright green
          "a6a6a6" # 11 bright yellow
          "b3b3b3" # 12 bright blue
          "bfbfbf" # 13 bright magenta
          "cccccc" # 14 bright cyan
          "f2f2f2" # 15 bright white
        ];
      };
    in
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
        initrd.systemd.services = {
          nick-plymouth-unlocked = {
            description = "Start the Nickel Plymouth animation after unlocking disks";
            wantedBy = [ "initrd-root-fs.target" ];
            after = [
              "cryptsetup.target"
              "plymouth-start.service"
              "sysroot.mount"
            ];
            before = [ "initrd-root-fs.target" ];
            unitConfig = {
              DefaultDependencies = false;
              ConditionPathIsMountPoint = "/sysroot";
              ConditionPathExists = "/run/plymouth/pid";
            };
            serviceConfig = {
              Type = "oneshot";
              ExecStart = "-${plymouth} ${unlockedStatus}";
              TimeoutStartSec = "1s";
            };
          };
          # Replace "cryptroot" with your LUKS device name from
          # boot.initrd.luks.devices.<name>
          "systemd-cryptsetup@" = {
            unitConfig.OnFailure = lib.mkAfter [ "luks-poweroff.service" ];
          };

          luks-poweroff = {
            description = "Power off 30s after LUKS unlock failure/timeout";
            unitConfig.DefaultDependencies = false;
            serviceConfig = {
              Type = "oneshot";
              ExecStart = "${pkgs.bash}/bin/sh -c 'sleep 30; systemctl --force --force poweroff'";
            };
          };

        };
        initrd.luks.timeout = 60;
        plymouth = {
          enable = true;
          theme = "nick";
          themePackages = [ theme ];
        };
        initrd.systemd.storePaths = [ theme ];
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
      # Retry after switch-root in case Plymouth reloaded its theme.
      systemd.services.plymouth-read-write.serviceConfig.ExecStartPost =
        "-${timeout} 1s ${plymouth} ${unlockedStatus}";

      hardware.cpu.intel.updateMicrocode = lib.mkIf config.dendrix.hasIntel true;
    };
}
