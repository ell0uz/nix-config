{ inputs, ... }: {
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
          "24273a" # 0  base         (background)
          "ed8796" # 1  red
          "a6da95" # 2  green        (accent)
          "eed49f" # 3  yellow
          "8aadf4" # 4  blue
          "f5bde6" # 5  pink / magenta
          "8bd5ca" # 6  teal
          "cad3f5" # 7  text         (foreground)
          "5b6078" # 8  surface2     (bright black)
          "ed8796" # 9  red          (bright red)
          "a6da95" # 10 green        (bright green)
          "eed49f" # 11 yellow       (bright yellow)
          "8aadf4" # 12 blue         (bright blue)
          "f5bde6" # 13 pink         (bright magenta)
          "8bd5ca" # 14 teal         (bright cyan)
          "a5adcb" # 15 subtext0     (bright white)
        ];
        ttfx = inputs.ttfx.packages.${pkgs.stdenv.hostPlatform.system}.ttfx;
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
