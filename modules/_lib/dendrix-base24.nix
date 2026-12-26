{ lib }:
let
  base16Slots = [
    "base00"
    "base01"
    "base02"
    "base03"
    "base04"
    "base05"
    "base06"
    "base07"
    "base08"
    "base09"
    "base0A"
    "base0B"
    "base0C"
    "base0D"
    "base0E"
    "base0F"
  ];
  base24Extra = [
    "base10"
    "base11"
    "base12"
    "base13"
    "base14"
    "base15"
    "base16"
    "base17"
  ];

  # base16 → base24 mirror: base10..17 default to base08..0F
  mirror = {
    base10 = "base08";
    base11 = "base09";
    base12 = "base0A";
    base13 = "base0B";
    base14 = "base0C";
    base15 = "base0D";
    base16 = "base0E";
    base17 = "base0F";
  };

  # Perceived luminance of a 6-char hex (no #). Defensive against garbage.
  luminance =
    hex:
    if builtins.stringLength hex != 6 then
      0.5
    else
      let
        r = lib.fromHexString (lib.substring 0 2 hex) / 255.0;
        g = lib.fromHexString (lib.substring 2 2 hex) / 255.0;
        b = lib.fromHexString (lib.substring 4 2 hex) / 255.0;
      in
      0.299 * r + 0.587 * g + 0.114 * b;

  normalizeHex =
    v:
    let
      v' = lib.removePrefix "#" v;
    in
    lib.toUpper v';

  normalizePalette = raw: lib.mapAttrs (_: normalizeHex) raw;

  # Line scanner for tinted-theming YAML. Not a YAML parser — doesn't need to be.
  # Handles quoted/unquoted values, optional leading #, optional trailing comment.
  # Extracts baseXX lines plus system/name/author/variant metadata.
  scanYaml =
    text:
    let
      lines = lib.splitString "\n" text;

      matchPalette =
        line:
        let
          m = builtins.match "[[:space:]]*(base[0-9A-Fa-f]{2})[[:space:]]*:[[:space:]]*[\"']?#?([0-9A-Fa-f]{6})[\"']?[[:space:]]*(#.*)?" line;
        in
        if m == null then null else lib.nameValuePair (builtins.elemAt m 0) (builtins.elemAt m 1);

      matchMeta =
        line:
        let
          m = builtins.match "[[:space:]]*(system|name|author|variant)[[:space:]]*:[[:space:]]*[\"']?([^\"'\n]+?)[\"']?[[:space:]]*(#.*)?" line;
        in
        if m == null then
          null
        else
          lib.nameValuePair (builtins.elemAt m 0) (lib.trim (builtins.elemAt m 1));

      palettePairs = lib.filter (x: x != null) (map matchPalette lines);
      metaPairs = lib.filter (x: x != null) (map matchMeta lines);
    in
    {
      palette = lib.listToAttrs palettePairs;
      meta = lib.listToAttrs metaPairs;
    };

  # Fill missing base10..17 from base08..0F. No-op for real base24 schemes.
  fillBase24 =
    pal: pal // lib.genAttrs (lib.filter (s: !(pal ? ${s})) base24Extra) (s: pal.${mirror.${s}});

  hasAnyBase =
    x:
    builtins.isAttrs x && lib.any (k: builtins.match "base[0-9A-Fa-f]{2}" k != null) (lib.attrNames x);

  # scheme → { palette; meta }
  # Accepts:
  #   - path (Nix path or string) to YAML
  #   - flat attrset    { base00 = "hex"; ... }
  #   - full attrset    { palette = {...}; variant = "dark"; system = "base24";
  #                       name = "..."; author = "..."; }
  resolve =
    {
      scheme,
      override ? { },
    }:
    let
      parsed =
        if builtins.isPath scheme || builtins.isString scheme then
          scanYaml (builtins.readFile scheme)
        else if builtins.isAttrs scheme && scheme ? palette then
          {
            inherit (scheme) palette;
            meta = removeAttrs scheme [ "palette" ];
          }
        else if hasAnyBase scheme then
          {
            palette = scheme;
            meta = { };
          }
        else
          throw "dendrix.base24.scheme: expected path, flat palette attrset, or full scheme attrset";

      rawPalette = parsed.palette;
      inherit (parsed) meta;

      # Apply override before fill so a base08 override also updates mirrored base10
      afterOverride = rawPalette // override;
      normalized = normalizePalette afterOverride;
      filled = fillBase24 normalized;

      system = meta.system or (if lib.all (s: rawPalette ? ${s}) base24Extra then "base24" else "base16");
    in
    {
      palette = filled;
      meta = {
        inherit system;
        variant = meta.variant or null;
        name = meta.name or null;
        author = meta.author or null;
      };
    };

  # Named accessors for features that don't want to remember which base0X is what
  semantic = c: {
    background = c.base00;
    foreground = c.base05;
    red = c.base08;
    orange = c.base09;
    yellow = c.base0A;
    green = c.base0B;
    cyan = c.base0C;
    blue = c.base0D;
    purple = c.base0E;
    brown = c.base0F;
    accent1 = c.base10;
    accent2 = c.base11;
    accent3 = c.base12;
    accent4 = c.base13;
    accent5 = c.base14;
    accent6 = c.base15;
    accent7 = c.base16;
    accent8 = c.base17;
  };
in
{
  inherit
    base16Slots
    base24Extra
    luminance
    scanYaml
    resolve
    semantic
    ;
}
