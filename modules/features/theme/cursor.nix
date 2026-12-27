{
  flake.modules.nixos.cursor =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      dendrix.cursor = lib.mkDefault {
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Classic";
        size = 24;
      };

      environment.sessionVariables = {
        XCURSOR_THEME = config.dendrix.cursor.name;
        XCURSOR_SIZE = toString config.dendrix.cursor.size;
      };
    };

  flake.modules.homeManager.cursor =
    { osConfig, ... }:
    {
      home.pointerCursor = {
        enable = true;
        package = osConfig.dendrix.cursor.package;
        name = osConfig.dendrix.cursor.name;
        size = osConfig.dendrix.cursor.size;
        gtk.enable = true;
        x11.enable = true;
      };
    };
}
