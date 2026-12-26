{
  flake.modules.homeManager.cursor =
    { pkgs, ... }:
    {
      stylix.cursor = {
        enable = true;
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Classic";
        size = 24;
      };
    };
}
