{
  flake.modules.nixos = {
    programs.tack = {
      enable = true;
      nixConfTokens = true;
    };
  };
}
