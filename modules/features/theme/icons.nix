{
  flake.modules.nixos.icons =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      isDark = (config.dendrix.base24Meta.polarity or "dark") == "dark";
    in
    {
      dendrix.icons = lib.mkDefault {
        package = pkgs.gruvbox-plus-icons;
        name = if isDark then "Gruvbox-Plus-Dark" else "Gruvbox-Plus-Light";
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
