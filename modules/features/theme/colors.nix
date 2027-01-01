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

      resolved = b24.resolveWithPolarity {
        inherit (cfg) scheme override polarity;
      };
    in
    {
      dendrix = {
        scheme = lib.mkDefault theme.scheme;
        schemes = lib.mkDefault theme.schemes;
        override = lib.mkDefault theme.override;
        polarity = lib.mkDefault theme.polarity;
        colors = lib.mkDefault resolved.palette;
        colorsSemantic = lib.mkDefault resolved.colorsSemantic;
        base24Meta = lib.mkDefault resolved.meta;
      };
    };
}
