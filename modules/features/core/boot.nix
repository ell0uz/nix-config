{ inputs, ... }:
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

      c = config.dendrix.colors;

      stripHash = hex: lib.toUpper (lib.removePrefix "#" hex);

      # Fallback contrast helper if your module doesn't import dendrix.base24 directly.

      # Returns RRGGBB (no '#') to match limine.style.* options.

      bg = stripHash c.base00;
      bgBright = stripHash (c.base01 or c.base00);
      fg = stripHash c.base05;
      fgBright = stripHash c.base06;

      # Semicolon-separated 8-color RRGGBB palettes for Limine's graphical terminal.
      palette = lib.concatStringsSep ";" [
        (stripHash c.base00) # 0 black
        (stripHash c.base08) # 1 red
        (stripHash c.base0B) # 2 green
        (stripHash c.base0A) # 3 yellow / brown
        (stripHash c.base0D) # 4 blue
        (stripHash c.base0E) # 5 magenta
        (stripHash c.base0C) # 6 cyan
        (stripHash c.base05) # 7 gray / white
      ];

      brightPalette = lib.concatStringsSep ";" [
        (stripHash c.base03) # 8  bright black
        (stripHash c.base08) # 9  bright red
        (stripHash c.base0B) # 10 bright green
        (stripHash c.base0A) # 11 bright yellow
        (stripHash c.base0D) # 12 bright blue
        (stripHash c.base0E) # 13 bright magenta
        (stripHash c.base0C) # 14 bright cyan
        (stripHash c.base06) # 15 bright white
      ];

      theme = pkgs.callPackage ./plymouth/_theme.nix {
        colors = with config.dendrix.colors; [
          base00 # 0  background
          base08 # 1  red
          base0B # 2  green
          base0A # 3  yellow
          base0D # 4  blue
          base0E # 5  magenta
          base0C # 6  cyan
          base05 # 7  foreground
          base03 # 8  bright black (gray surface)
          base08 # 9  bright red
          base0B # 10 bright green
          base0A # 11 bright yellow
          base0D # 12 bright blue
          base0E # 13 bright magenta
          base0C # 14 bright cyan
          base06 # 15 bright white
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

            # Keep wallpapers/backdrop unset here; theme the graphical terminal and UI chrome.
            style = {
              wallpapers = [ ];
              graphicalTerminal = {
                enable = true;
                inherit palette brightPalette;
                background = bg;
                foreground = fg;
                brightBackground = bgBright;
                brightForeground = fgBright;
              };
              interface = {
                # Limine interface colors are ANSI palette index strings ("0".."7").
                brandingColor = "4"; # base0D (blue)
                helpColor = "7"; # base05 (foreground)
                helpColorBright = "7"; # base05 (foreground)
                branding = "NICKEL";
              };
            };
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
