{
  lib,
  config,
  inputs,
  ...
}:
let
  b24 = import ../_lib/dendrix-base24.nix { inherit lib; };

  cfg = config.dendrix;

  resolved = b24.resolve {
    inherit (cfg) scheme;
    inherit (cfg) override;
  };

  # Fail at `nix flake check` / `nix eval .#dendrix.colors` — before any host.
  checkedPalette =
    let
      p = resolved.palette;
    in
    if !(lib.all (s: p ? ${s}) b24.base16Slots) then
      throw "dendrix: scheme is missing a base00..base0F slot"
    else if !(lib.all (v: builtins.match "[0-9A-F]{6}" v != null) (lib.attrValues p)) then
      throw "dendrix: scheme contains a non-6-hex value"
    else
      p;

  palette = checkedPalette;

  resolvedPolarity =
    if cfg.polarity != "either" then
      cfg.polarity
    else if resolved.meta.variant == "light" then
      "light"
    else if resolved.meta.variant == "dark" then
      "dark"
    else if palette ? base00 && b24.luminance palette.base00 > 0.5 then
      "light"
    else
      "dark";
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
      scheme = lib.mkDefault config.dendrix.schemes.light;
      colors = palette;
      colorsSemantic = b24.semantic palette;
      base24Meta = resolved.meta // {
        polarity = resolvedPolarity;
      };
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
