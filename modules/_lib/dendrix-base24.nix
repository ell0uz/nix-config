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

  # Standard Base24 fallback mapping:
  # base10..11 are dark background/surface extras; base12..17 are bright/extra accents.
  mirror = {
    base10 = "base00";
    base11 = "base01";
    base12 = "base08";
    base13 = "base0A";
    base14 = "base0B";
    base15 = "base0C";
    base16 = "base0D";
    base17 = "base0E";
  };

  # Perceived luminance of a 6-char hex (no #). Defensive against invalid input.
  luminance =
    hex:
    if builtins.stringLength hex != 6 then
      0.5
    else
      let
        r = (lib.fromHexString (lib.substring 0 2 hex)) / 255.0;
        g = (lib.fromHexString (lib.substring 2 2 hex)) / 255.0;
        b = (lib.fromHexString (lib.substring 4 2 hex)) / 255.0;
      in
      0.299 * r + 0.587 * g + 0.114 * b;

  normalizeHex =
    v:
    let
      v' = lib.removePrefix "#" (lib.trim (toString v));
    in
    lib.toUpper v';

  normalizePalette = raw: lib.mapAttrs (_: normalizeHex) raw;

  # Line scanner for tinted-theming YAML.
  scanYaml =
    text:
    let
      lines = lib.splitString "\n" text;

      matchPalette =
        line:
        let
          m = builtins.match "[[:space:]]*(base[0-9A-Fa-f]{2})[[:space:]]*:[[:space:]]*[\"']?#?([0-9A-Fa-f]{6})[\"']?[[:space:]]*(#.*)?$" line;
        in
        if m == null then
          null
        else
          lib.nameValuePair (builtins.elemAt m 0) (builtins.elemAt m 1);

      matchMeta =
        line:
        let
          quoted = builtins.match "[[:space:]]*(system|name|author|variant)[[:space:]]*:[[:space:]]*\"([^\"]*)\"[[:space:]]*(#.*)?$" line;
          singleQuoted = builtins.match "[[:space:]]*(system|name|author|variant)[[:space:]]*:[[:space:]]*'([^']*)'[[:space:]]*(#.*)?$" line;
          unquoted = builtins.match "[[:space:]]*(system|name|author|variant)[[:space:]]*:[[:space:]]*([^#]+)$" line;
          m =
            if quoted != null then
              quoted
            else if singleQuoted != null then
              singleQuoted
            else
              unquoted;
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

  # Fill missing base10..17 from mirror slots only when those source slots exist.
  fillBase24 =
    pal:
    let
      missing = lib.filter (s: !(pal ? ${s}) && (pal ? ${mirror.${s}})) base24Extra;
    in
    pal // lib.genAttrs missing (s: pal.${mirror.${s}});

  hasAnyBase =
    x:
    builtins.isAttrs x
    && lib.any (k: builtins.match "base[0-9A-Fa-f]{2}" k != null) (lib.attrNames x);

  validateHex =
    k: v:
    lib.assertMsg (builtins.match "[0-9A-Fa-f]{6}" v != null)
      "dendrix.base24: invalid hex color for ${k}: '${v}'";

  # scheme -> { palette; meta }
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

      afterOverride = rawPalette // override;
      normalized = normalizePalette afterOverride;
      filled = fillBase24 normalized;

      checked = lib.mapAttrs (k: v: lib.warnIf (builtins.match "[0-9A-Fa-f]{6}" v == null)
        "dendrix.base24: non-6-digit hex for ${k}: '${v}'" v) filled;

      system =
        meta.system or (if lib.all (s: rawPalette ? ${s}) base24Extra then "base24" else "base16");
    in
    {
      palette = checked;
      meta = {
        inherit system;
        variant = meta.variant or null;
        name = meta.name or null;
        author = meta.author or null;
      };
    };

  # Named accessors for features that don't want to remember which base0X is what.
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
    surfaceDark = c.base10;
    surfaceAlt = c.base11;
    brightRed = c.base12;
    brightYellow = c.base13;
    brightGreen = c.base14;
    brightCyan = c.base15;
    brightBlue = c.base16;
    brightPurple = c.base17;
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