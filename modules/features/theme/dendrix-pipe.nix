{
  flake.modules.nixos.dendrix-pipe = { theme, lib, ... }: {
    dendrix = {
      colors = lib.mkDefault theme.colors;
      colorsSemantic = lib.mkDefault theme.colorsSemantic;
      base24Meta = lib.mkDefault theme.base24Meta;
    };
  };
}
