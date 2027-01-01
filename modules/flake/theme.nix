{
  lib,
  config,
  inputs,
  ...
}:
let
  b24 = import ../_lib/dendrix-base24.nix { inherit lib; };

  cfg = config.dendrix;

  # Fail at `nix flake check` / `nix eval .#dendrix.colors` — before any host.
  resolved = b24.resolveWithPolarity {
    inherit (cfg) scheme override polarity;
  };

  inherit (resolved) palette;
in
{
  options.dendrix = {
    scheme = lib.mkOption {
      type = lib.types.nullOr (
        lib.types.oneOf [
          lib.types.path
          lib.types.str
          lib.types.attrs
        ]
      );
      default = null;
      description = ''
        Global base16/base24 scheme for all hosts. Path to a tinted-theming
        YAML file, or an inline attrset (flat palette or full scheme).
      '';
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
      description = "Named base16/base24 schemes for dark/light mode specialisations.";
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
      description = "Resolved base16/base24 palette (uppercase hex, no #).";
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
  };

  config = {
    dendrix = {
      schemes = {
        dark = "${inputs.tinted-theming}/base24/gruvbox-dark.yaml";
        light = "${inputs.tinted-theming}/base24/catppuccin-latte.yaml";
      };
      scheme = lib.mkDefault config.dendrix.schemes.dark;
      colors = palette;
      inherit (resolved) colorsSemantic;
      base24Meta = resolved.meta;
    };

    flake.lib.base24 = b24;

    flake.dendrix = {
      inherit (config.dendrix)
        scheme
        schemes
        override
        polarity
        colors
        colorsSemantic
        base24Meta
        ;
    };
  };
}
