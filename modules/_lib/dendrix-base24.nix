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

  normalizeSlot =
    k:
    let
      s = lib.toLower (lib.trim (toString k));
      prefix = lib.substring 0 4 s;
      suffix = lib.toUpper (lib.substring 4 2 s);
    in
    if builtins.match "base[0-9a-f]{2}" s != null then "${prefix}${suffix}" else k;

  normalizeHex =
    v:
    let
      cleaned = lib.toUpper (lib.removePrefix "#" (lib.trim (toString v)));
    in
    if builtins.match "[0-9A-F]{6}" cleaned != null then cleaned else cleaned;

  # sRGB -> linear -> relative luminance (WCAG-style) for real contrast checks. # fallback below if needed

  relativeLuminance =
    hex:
    if builtins.stringLength hex != 6 || builtins.match "[0-9A-Fa-f]{6}" hex == null then
      0.5
    else
      let
        r = (lib.fromHexString (lib.substring 0 2 hex)) / 255.0;
        g = (lib.fromHexString (lib.substring 2 2 hex)) / 255.0;
        b = (lib.fromHexString (lib.substring 4 2 hex)) / 255.0;
      in
      0.2126 * r + 0.7152 * g + 0.0722 * b;

  # Fast perceptual brightness (kept for cheap sorting/comparisons).
  luminance =
    hex:
    if builtins.stringLength hex != 6 || builtins.match "[0-9A-Fa-f]{6}" hex == null then
      0.5
    else
      let
        r = (lib.fromHexString (lib.substring 0 2 hex)) / 255.0;
        g = (lib.fromHexString (lib.substring 2 2 hex)) / 255.0;
        b = (lib.fromHexString (lib.substring 4 2 hex)) / 255.0;
      in
      0.299 * r + 0.587 * g + 0.114 * b;

  contrastRatio =
    hexA: hexB:
    let
      l1 = relativeLuminance hexA;
      l2 = relativeLuminance hexB;
      lighter = if l1 > l2 then l1 else l2;
      darker = if l1 > l2 then l2 else l1;
    in
    (lighter + 0.05) / (darker + 0.05);

  # Pick the higher-contrast foreground from two candidates (e.g., base05 vs base07, or base00 vs base01).
  bestInk =
    bgHex: candidates:
    let
      scored = map (c: {
        hex = c;
        score = contrastRatio bgHex c;
      }) candidates;
      sorted = builtins.sort (a: b: a.score > b.score) scored;
    in
    (builtins.head sorted).hex;

  normalizePalette =
    raw: lib.mapAttrs' (k: v: lib.nameValuePair (normalizeSlot k) (normalizeHex v)) raw;

  scanYaml =
    text:
    let
      lines = lib.splitString "\n" (lib.replaceStrings [ "\r\n" ] [ "\n" ] text);

      matchPalette =
        line:
        let
          m = builtins.match "[[:space:]]*(base[0-9A-Fa-f]{2})[[:space:]]*:[[:space:]]*['\"]?#?([0-9A-Fa-f]{6})['\"]?[[:space:]]*(#.*)?[[:space:]]*" line;
        in
        if m == null then
          null
        else
          lib.nameValuePair (normalizeSlot (builtins.elemAt m 0)) (normalizeHex (builtins.elemAt m 1));

      matchMeta =
        line:
        let
          m = builtins.match "[[:space:]]*(system|name|author|variant)[[:space:]]*:[[:space:]]*['\"]?([^'\"#]*?)['\"]?[[:space:]]*(#.*)?[[:space:]]*" line;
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

  fillBase24 =
    pal:
    let
      missing = lib.filter (s: !(pal ? ${s}) && (pal ? ${mirror.${s}})) base24Extra;
    in
    pal // lib.genAttrs missing (s: pal.${mirror.${s}});

  hasAnyBase =
    x:
    builtins.isAttrs x
    && lib.any (k: builtins.match "base[0-9A-Fa-f]{2}" (lib.toLower k) != null) (lib.attrNames x);

  resolve =
    {
      scheme,
      override ? { },
      variant ? null,
    }:
    let
      parsed =
        if builtins.isPath scheme || builtins.isString scheme then
          scanYaml (builtins.readFile scheme)
        else if builtins.isAttrs scheme && scheme ? palette then
          {
            palette = normalizePalette scheme.palette;
            meta = removeAttrs scheme [ "palette" ];
          }
        else if hasAnyBase scheme then
          {
            palette = normalizePalette scheme;
            meta = { };
          }
        else
          throw "dendrix.base24.resolve: expected path, flat palette attrset, or full scheme attrset";

      inherit (parsed) meta;
      baseNormalized = normalizePalette parsed.palette;
      overrideNormalized = normalizePalette override;

      # Fill base24 slots before applying overrides so overrides can intentionally
      # replace base10..17 (e.g., giving Nord distinct tooltip/surface separation).
      filled = fillBase24 baseNormalized;
      merged = filled // overrideNormalized;

      checked = lib.mapAttrs (
        k: v:
        lib.warnIf (
          builtins.match "[0-9A-F]{6}" v == null
        ) "dendrix.base24: non-6-digit hex for ${k}: '${v}'" v
      ) merged;

      resolvedVariant =
        if variant != null then
          variant
        else if meta ? variant && meta.variant != null then
          meta.variant
        else if luminance checked.base00 < 0.45 then
          "dark"
        else
          "light";

      system =
        meta.system or (if lib.all (s: baseNormalized ? ${s}) base24Extra then "base24" else "base16");
    in
    {
      palette = checked;
      meta = {
        inherit system;
        variant = resolvedVariant;
        name = meta.name or null;
        author = meta.author or null;
      };
    };

  # Resolve a scheme, validate the base00..base0F slots, and derive polarity.
  # Used by both the flake-level theme options and NixOS-level propagation so
  # specialisations resolve their own scheme rather than inheriting a cached palette.
  resolveWithPolarity =
    {
      scheme,
      override ? { },
      polarity ? "either",
    }:
    let
      resolved = resolve { inherit scheme override; };
      p = resolved.palette;
      palette =
        if !(lib.all (s: p ? ${s}) base16Slots) then
          throw "dendrix: scheme is missing a base00..base0F slot"
        else if !(lib.all (v: builtins.match "[0-9A-F]{6}" v != null) (lib.attrValues p)) then
          throw "dendrix: scheme contains a non-6-hex value"
        else
          p;
      resolvedPolarity =
        if polarity != "either" then
          polarity
        else if resolved.meta.variant == "light" then
          "light"
        else if resolved.meta.variant == "dark" then
          "dark"
        else if luminance palette.base00 > 0.5 then
          "light"
        else
          "dark";
    in
    {
      inherit palette;
      meta = resolved.meta // {
        polarity = resolvedPolarity;
      };
      colorsSemantic = semantic palette;
    };

  semantic =
    c:
    let
      bg = c.base00;
      fg = c.base05;
      surface = c.base01;
      elevated = c.base02;
    in
    {
      background = bg;
      foreground = fg;
      muted = c.base03;
      subtleText = c.base04;
      brightText = c.base06;
      lightestText = c.base07;
      red = c.base08;
      orange = c.base09;
      yellow = c.base0A;
      green = c.base0B;
      cyan = c.base0C;
      blue = c.base0D;
      purple = c.base0E;
      brown = c.base0F;
      inherit surface;
      inherit elevated;
      surfaceDark = c.base10;
      surfaceAlt = c.base11;
      brightRed = c.base12;
      brightYellow = c.base13;
      brightGreen = c.base14;
      brightCyan = c.base15;
      brightBlue = c.base16;
      brightPurple = c.base17;
      # Contrast-aware helpers for popups/tooltips/disabled controls:
      tooltipBg = elevated;
      tooltipFg = bestInk elevated [
        c.base07
        c.base06
        c.base05
        c.base00
      ];
      disabledFg = bestInk surface [
        c.base03
        c.base04
      ];
    };

  # Text-only .tdesktop-theme generator (colors.tdesktop-theme format).
  toTdesktopTheme =
    resolved:
    let
      c = resolved.palette;
      s = semantic c;
      hex = k: "#${c.${k}}";
      lines = [
        "windowBg: #${s.background};"
        "windowFg: #${s.foreground};"
        "windowBgOver: #${s.surface};"
        "windowBgRipple: #${s.elevated};"
        "windowFgOver: #${s.foreground};"
        "windowSubTextFg: #${s.subtleText};"
        "windowBoldFg: #${s.brightText};"
        "windowBoldFgOver: #${s.lightestText};"
        "windowBgActive: ${hex "base0D"};"
        "windowFgActive: #${s.tooltipFg};"
        "windowShadowFg: #${s.surfaceDark};"
        "windowShadowFgFallback: #${s.surfaceDark};"
        "borderFg: #${s.elevated};"
        "activeButtonBg: ${hex "base0D"};"
        "activeButtonBgOver: ${hex "base0C"};"
        "activeButtonFg: #${s.tooltipFg};"
        "dialogsBg: #${s.background};"
        "dialogsNameFg: #${s.brightText};"
        "dialogsChatIconFg: #${s.subtleText};"
        "dialogsDateFg: #${s.subtleText};"
        "dialogsTextFg: #${s.subtleText};"
        "dialogsTextFgService: ${hex "base0C"};"
        "dialogsDraftFg: ${hex "base08"};"
        "dialogsUnreadBg: ${hex "base0D"};"
        "dialogsUnreadBgMuted: #${s.elevated};"
        "dialogsUnreadFg: #${s.tooltipFg};"
        "dialogsBgOver: #${s.surface};"
        "dialogsBgActive: ${hex "base0D"};"
        "dialogsNameFgActive: #${s.tooltipFg};"
        "dialogsTextFgActive: #${s.tooltipFg};"
        "historyPeerUserpicFg: ${hex "base0D"};"
        "msgOutBg: #${s.surface};"
        "msgOutBgSelected: #${s.elevated};"
        "msgInBg: #${s.background};"
        "msgInBgSelected: #${s.elevated};"
        "msgServiceBg: #${s.surface};"
        "msgServiceBgSelected: #${s.elevated};"
        "msgServiceFg: #${s.brightText};"
        "msgImgReplyBg: #${s.tooltipBg};"
        "msgImgReplyFg: #${s.tooltipFg};"
        "trayCounterBg: ${hex "base08"};"
        "trayCounterFg: #${s.tooltipFg};"
        "boxBg: #${s.surface};"
        "boxTextFg: #${s.foreground};"
        "boxTitleFg: #${s.brightText};"
        "tooltipBg: #${s.tooltipBg};"
        "tooltipFg: #${s.tooltipFg};"
        "tooltipBorderFg: #${s.elevated};"
        "menuBg: #${s.surface};"
        "menuBgOver: #${s.elevated};"
        "menuFg: #${s.foreground};"
        "menuFgDisabled: #${s.disabledFg};"
        "menuIconFg: #${s.subtleText};"
        "menuIconFgOver: #${s.brightText};"
      ];
    in
    lib.concatStringsSep "\n" lines + "\n";
in
{
  inherit
    base16Slots
    base24Extra
    luminance
    relativeLuminance
    contrastRatio
    bestInk
    scanYaml
    resolve
    resolveWithPolarity
    semantic
    toTdesktopTheme
    ;
}
