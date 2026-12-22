{
  flake.modules.homeManager.cursor =
    { pkgs, ... }:
    {
      stylix.cursor = {
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Classic";
        size = 24;
      };
    };
}
