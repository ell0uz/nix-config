{ lib, ... }:
let
  fontEntry = lib.types.submodule {
    options = {
      package = lib.mkOption { type = lib.types.package; };
      name = lib.mkOption { type = lib.types.str; };
    };
  };

  unitFloat = lib.types.addCheck lib.types.float (x: x >= 0.0 && x <= 1.0);
  nonNegativeNumber = lib.types.addCheck lib.types.number (x: x >= 0);
  shellScaleNumber = lib.types.addCheck lib.types.number (x: x >= 0.0 && x <= 2.0);
  cornerShape = lib.types.enum [
    "smooth"
    "circular"
  ];
in
{
  options.dendrix = {
    hostname = lib.mkOption {
      type = lib.types.str;
      description = "Hostname of this machine";
    };

    userName = lib.mkOption {
      type = lib.types.str;
      description = "User name for the primary user";
      default = "nixos";
    };

    hasIntel = lib.mkOption {
      type = lib.types.bool;
      description = "Whether this machine has an Intel GPU";
      default = false;
    };

    hasNvidia = lib.mkOption {
      type = lib.types.bool;
      description = "Whether this machine has an NVIDIA GPU";
      default = false;
    };

    isWSL = lib.mkOption {
      type = lib.types.bool;
      description = "Whether this machine is running under WSL";
      default = false;
    };

    hasImpermanence = lib.mkOption {
      type = lib.types.bool;
      description = "Whether this machine has Impermanence";
      default = false;
    };

    keyring.inheritLuksKey = lib.mkEnableOption "passing an available systemd-initrd LUKS key to PAM";

    system = lib.mkOption {
      type = lib.types.enum [
        "x86_64-linux"
        "aarch64-linux"
      ];
      description = "System architecture for this host";
    };

    stateVersion = lib.mkOption {
      type = lib.types.str;
      description = "NixOS state version for this host";
    };

    homeStateVersion = lib.mkOption {
      type = lib.types.str;
      description = "Home Manager state version for this host";
    };

    scheme = lib.mkOption {
      type = lib.types.nullOr (
        lib.types.oneOf [
          lib.types.path
          lib.types.str
          lib.types.attrs
        ]
      );
      default = null;
      description = "Base16/base24 scheme for this host/specialisation.";
    };

    schemes = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.oneOf [
          lib.types.path
          lib.types.str
          lib.types.attrs
        ]
      );
      default = { };
      description = "Named base16/base24 schemes (dark/light) for specialisations.";
    };

    override = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Per-slot hex overrides applied after scheme load.";
    };

    polarity = lib.mkOption {
      type = lib.types.enum [
        "either"
        "light"
        "dark"
      ];
      default = "either";
      description = ''
        Force dark/light polarity. "either" defers to scheme variant, then
        to base00 luminance.
      '';
    };

    colors = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Resolved base16/base24 palette.";
    };

    colorsSemantic = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Semantic aliases of dendrix.colors (background, foreground, red, ...).";
    };

    base24Meta = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
      description = "Scheme metadata + resolved polarity (name, author, variant, system, polarity).";
    };
    fonts = lib.mkOption {
      description = "Fonts. No defaults: every host must set all fields.";
      type = lib.types.submodule {
        options = {
          serif = lib.mkOption { type = fontEntry; };
          sansSerif = lib.mkOption { type = fontEntry; };
          monospace = lib.mkOption { type = fontEntry; };
          emoji = lib.mkOption { type = fontEntry; };

          packages = lib.mkOption {
            type = lib.types.listOf lib.types.package;
          };

          sizes = lib.mkOption {
            type = lib.types.submodule {
              options = {
                applications = lib.mkOption { type = lib.types.int; };
                terminal = lib.mkOption { type = lib.types.int; };
                popups = lib.mkOption { type = lib.types.int; };
                desktop = lib.mkOption { type = lib.types.int; };
              };
            };
          };
        };
      };
    };

    icons = lib.mkOption {
      description = "Icon theme. No defaults: every host must set both fields.";
      type = lib.types.submodule {
        options = {
          package = lib.mkOption { type = lib.types.package; };
          name = lib.mkOption { type = lib.types.str; };
        };
      };
    };

    cursor = lib.mkOption {
      description = "Cursor theme. No defaults: every host must set all fields.";
      type = lib.types.submodule {
        options = {
          package = lib.mkOption { type = lib.types.package; };
          name = lib.mkOption { type = lib.types.str; };
          size = lib.mkOption { type = lib.types.int; };
        };
      };
    };

    opacity = lib.mkOption {
      description = "Per-surface opacity (0.0-1.0). No defaults; hosts must set all fields.";
      type = lib.types.submodule {
        options = {
          applications = lib.mkOption { type = unitFloat; };
          terminal = lib.mkOption { type = unitFloat; };
          desktop = lib.mkOption { type = unitFloat; };
          popups = lib.mkOption { type = unitFloat; };
        };
      };
    };

    radius = lib.mkOption {
      description = ''
        Corner radii in logical pixels for the compositor, Noctalia shell, and overlays.
        No defaults; theme/radius.nix supplies them.
      '';
      type = lib.types.submodule {
        options = {
          window = lib.mkOption { type = nonNegativeNumber; };
          shape = lib.mkOption {
            type = cornerShape;
            description = ''
              Umbriel corner curve: "smooth" uses a G2 L4 superellipse (squircle),
              "circular" uses plain circular arcs.
            '';
          };
          shellScale = lib.mkOption { type = shellScaleNumber; };
          bar = lib.mkOption { type = nonNegativeNumber; };
          capsule = lib.mkOption { type = nonNegativeNumber; };
          dock = lib.mkOption { type = nonNegativeNumber; };
          overlay = lib.mkOption { type = nonNegativeNumber; };
        };
      };
    };

    image = lib.mkOption {
      description = "Wallpaper path or package, or null.";
      type = lib.types.nullOr (lib.types.either lib.types.path lib.types.package);
      default = null;
    };
  };
}
