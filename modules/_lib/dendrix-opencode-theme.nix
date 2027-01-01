# Generates an OpenCode 2 (V2) theme JSON from the dark and light Base24 schemes.
# Excluded from import-tree by the leading underscore; imported explicitly by
# modules/features/apps/opencode.nix.
{ lib, b24 }:
let
  digits = "0123456789ABCDEF";

  hexByte =
    n:
    let
      clamped =
        if n < 0 then
          0
        else if n > 255 then
          255
        else
          n;
      hi = clamped / 16;
      lo = clamped - hi * 16;
    in
    "${builtins.substring hi 1 digits}${builtins.substring lo 1 digits}";

  ensureHex =
    v:
    if builtins.match "[0-9A-F]{6}" v != null then
      v
    else
      throw "dendrix-opencode-theme: expected 6-digit uppercase hex, got '${v}'";

  mixHex =
    a: b: t:
    let
      channel =
        offset:
        let
          x = lib.fromHexString (lib.substring offset 2 a);
          y = lib.fromHexString (lib.substring offset 2 b);
        in
        hexByte (builtins.floor (x + (y - x) * t + 0.5));
    in
    "${channel 0}${channel 2}${channel 4}";

  hueSteps = [
    100
    200
    300
    400
    500
    600
    700
    800
    900
  ];

  # Hue steps follow the mode's contrast direction (docs/themes):
  # 100 = foreground end, 400 = accent, 900 = background end.
  # Because dark palettes have a light base05/dark base00 and light palettes
  # the inverse, this single ramp works for both modes.
  ramp =
    fg: accent: bg:
    lib.genAttrs (map toString hueSteps) (
      s:
      let
        step = lib.toInt s;
        color =
          if step <= 400 then
            mixHex fg accent ((step - 100) / 300.0)
          else
            mixHex accent bg ((step - 400) / 500.0);
      in
      "#${color}"
    );

  hueSlots = {
    gray = "base04";
    red = "base08";
    orange = "base09";
    yellow = "base0A";
    green = "base0B";
    cyan = "base0C";
    blue = "base0D";
    purple = "base0E";
  };

  mkHues =
    c:
    let
      fg = ensureHex c.base05;
      bg = ensureHex c.base00;
      base = lib.mapAttrs (_: slot: ramp fg (ensureHex c.${slot}) bg) hueSlots;
    in
    base
    // {
      accent = "$hue.blue";
      interactive = "$hue.blue";
      neutral = "$hue.gray";
    };

  # All tokens use $hue.* / $text.* / $background.* references so that swapping
  # light.hue for dark.hue re-themes the entire TUI without duplicating tokens.
  baseTokens = {
    categorical = [
      "blue"
      "purple"
      "green"
      "orange"
      "red"
      "cyan"
      "yellow"
    ];
    text = {
      base = "$hue.neutral.100";
      muted = "$hue.neutral.200";
      faint = "$hue.neutral.300";
      selection = "$text.base";
      action = {
        primary = {
          base = "$text.base";
          "$hovered" = "$text.base";
          "$focused" = "$hue.interactive.200";
          "$selected" = "$hue.interactive.200";
          "$disabled" = "$hue.neutral.500";
        };
        secondary = {
          base = "$text.muted";
          "$hovered" = "$text.base";
          "$focused" = "$hue.interactive.200";
          "$selected" = "$hue.interactive.200";
          "$disabled" = "$hue.neutral.500";
        };
        destructive = {
          base = "$hue.red.200";
          "$hovered" = "$hue.red.100";
          "$focused" = "$hue.red.100";
          "$selected" = "$hue.red.100";
          "$disabled" = "$hue.neutral.500";
        };
      };
      formfield = {
        base = "$text.base";
        "$hovered" = "$hue.interactive.200";
        "$focused" = "$hue.interactive.200";
        "$pressed" = "$hue.interactive.200";
        "$selected" = "$hue.interactive.200";
        "$disabled" = "$hue.neutral.500";
      };
      feedback = {
        error.base = "$hue.red.200";
        warning.base = "$hue.orange.200";
        success.base = "$hue.green.200";
        info.base = "$hue.blue.200";
      };
    };
    background = {
      base = "$hue.neutral.900";
      selection = "$hue.interactive.700";
      raised = {
        base = "$hue.neutral.800";
        high = "$hue.neutral.700";
        max = "$hue.neutral.600";
      };
      action = {
        primary = {
          base = "$hue.interactive.700";
          "$hovered" = "$hue.interactive.600";
          "$focused" = "$hue.interactive.500";
          "$selected" = "$hue.interactive.600";
          "$disabled" = "$hue.neutral.800";
        };
        secondary = {
          base = "transparent";
          "$hovered" = "$hue.neutral.700";
          "$focused" = "$hue.interactive.700";
          "$selected" = "$hue.neutral.700";
          "$disabled" = "transparent";
        };
        destructive = {
          base = "$hue.red.700";
          "$hovered" = "$hue.red.600";
          "$focused" = "$hue.red.500";
          "$selected" = "$hue.red.600";
          "$disabled" = "$hue.neutral.800";
        };
      };
      formfield = {
        base = "$hue.neutral.800";
        "$hovered" = "$hue.neutral.700";
        "$focused" = "$hue.interactive.700";
        "$pressed" = "$hue.interactive.700";
        "$selected" = "$hue.interactive.700";
        "$disabled" = "$hue.neutral.800";
      };
      feedback = {
        error.base = "$hue.red.800";
        warning.base = "$hue.orange.800";
        success.base = "$hue.green.800";
        info.base = "$hue.blue.800";
      };
    };
    border.base = "$hue.neutral.700";
    scrollbar.base = "$hue.neutral.600";
    diff = {
      text = {
        added = "$hue.green.200";
        removed = "$hue.red.200";
        context = "$hue.neutral.300";
        hunkHeader = "$hue.blue.200";
      };
      background = {
        added = "$hue.green.800";
        removed = "$hue.red.800";
        context = "$hue.neutral.800";
      };
      highlight = {
        added = "$hue.green.700";
        removed = "$hue.red.700";
      };
      lineNumber = {
        text = "$hue.neutral.300";
        background = {
          added = "$hue.green.800";
          removed = "$hue.red.800";
        };
      };
    };
    syntax = {
      comment = "$hue.neutral.300";
      keyword = "$hue.purple.200";
      function = "$hue.blue.200";
      variable = "$hue.red.200";
      string = "$hue.green.200";
      number = "$hue.orange.200";
      type = "$hue.yellow.200";
      operator = "$hue.cyan.200";
      punctuation = "$hue.neutral.200";
    };
    markdown = {
      text = "$hue.neutral.100";
      heading = "$hue.purple.200";
      link = "$hue.blue.200";
      linkText = "$hue.cyan.200";
      code = "$hue.green.200";
      blockQuote = "$hue.yellow.200";
      emphasis = "$hue.yellow.200";
      strong = "$hue.orange.200";
      horizontalRule = "$hue.neutral.300";
      listItem = "$hue.blue.200";
      listEnumeration = "$hue.cyan.200";
      image = "$hue.blue.200";
      imageText = "$hue.cyan.200";
      codeBlock = "$hue.neutral.100";
    };
    "@dialog" = {
      background = {
        base = "$background.raised.base";
        action.primary."$hovered" = "$background.raised.max";
        action.secondary."$hovered" = "$background.raised.max";
      };
      "@footer".text.muted = "$hue.neutral.200";
    };
  };

  collectRefs =
    v:
    if builtins.isAttrs v then
      lib.concatLists (map (k: collectRefs v.${k}) (lib.attrNames v))
    else if builtins.isList v then
      lib.concatLists (map collectRefs v)
    else if builtins.isString v && lib.hasPrefix "$" v then
      [ v ]
    else
      [ ];

  checkRef =
    hues: tokens: ref:
    let
      parts = lib.splitString "." (lib.removePrefix "$" ref);
      head = builtins.head parts;
      rest = builtins.tail parts;
      ok =
        if head == "hue" then
          if builtins.length rest == 1 then
            builtins.isString (hues.${builtins.head rest} or null)
          else if builtins.length rest == 2 then
            let
              scale = hues.${builtins.elemAt rest 0} or null;
              step = builtins.elemAt rest 1;
            in
            (builtins.isAttrs scale && scale ? ${step})
            || (builtins.isString scale && lib.hasPrefix "$hue." scale)
          else
            false
        else
          lib.attrByPath parts null tokens != null;
    in
    if ok then true else throw "dendrix-opencode-theme: unresolved color reference '${ref}'";
in
{
  mkTheme =
    {
      schemes,
      override ? { },
    }:
    let
      dark = b24.resolveWithPolarity {
        scheme = schemes.dark;
        inherit override;
        polarity = "dark";
      };
      light = b24.resolveWithPolarity {
        scheme = schemes.light;
        inherit override;
        polarity = "light";
      };
      darkHues = mkHues dark.palette;
      lightHues = mkHues light.palette;
      document = {
        "$schema" = "https://opencode.ai/theme.json";
        base = baseTokens;
        dark.hue = darkHues;
        light.hue = lightHues;
      };
      refs = collectRefs baseTokens;
      checked = builtins.all (
        ref: checkRef (darkHues // lightHues) (baseTokens // { hue = darkHues; }) ref
      ) refs;
      # OpenCode's schema restricts syntax/markdown to hex or $hue.<name>.<step>.
      strictValue =
        v:
        builtins.isString v
        && (
          builtins.match "#[0-9A-Fa-f]{6}" v != null
          || builtins.match "\\$hue\\.[A-Za-z0-9_-]+\\.(100|200|300|400|500|600|700|800|900)" v != null
        );
      strictOk = builtins.all strictValue (
        lib.attrValues baseTokens.syntax ++ lib.attrValues baseTokens.markdown
      );
      categoricalOk = builtins.all (h: darkHues ? ${h}) baseTokens.categorical;
    in
    if checked && strictOk && categoricalOk then
      document
    else
      throw "dendrix-opencode-theme: invalid theme";
}
