{
  flake.modules.nixos.tack = {
    programs.tack = {
      enable = true;
      nixConfTokens = true;
    };
  };
}
