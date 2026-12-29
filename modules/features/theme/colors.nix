{
  flake.modules.nixos.colors =
    {
      config,
      theme,
      lib,
      ...
    }:
    let
      b24 = import ../../_lib/dendrix-base24.nix { inherit lib; };
      cfg = config.dendrix;

      resolved = b24.resolve {
        inherit (cfg) scheme override;
      };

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
      dendrix = {
        scheme = lib.mkDefault theme.scheme;
        schemes = lib.mkDefault theme.schemes;
        override = lib.mkDefault theme.override;
        polarity = lib.mkDefault theme.polarity;
        colors = lib.mkDefault palette;
        colorsSemantic = lib.mkDefault (b24.semantic palette);
        base24Meta = lib.mkDefault (
          resolved.meta
          // {
            polarity = resolvedPolarity;
          }
        );
      };
    };
}
