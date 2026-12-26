{
  flake.modules.nixos.icons =
    { lib, pkgs, ... }:
    {
      dendrix.icons = lib.mkDefault {
        package = pkgs.gruvbox-plus-icons;
        name = "Gruvbox-Plus-Dark";
      };
    };

  flake.modules.homeManager.icons =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      gtk.iconTheme = {
        package = osConfig.dendrix.icons.package;
        name = osConfig.dendrix.icons.name;
      };

      dconf.settings."org/gnome/desktop/interface".icon-theme = lib.mkDefault osConfig.dendrix.icons.name;
    };
}
