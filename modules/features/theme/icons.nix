{
  # flake.modules.homeManager.icons =
  #   {
  #     osConfig,
  #     lib,
  #     pkgs,
  #     ...
  #   }:
  #   let
  #     iconPackage = pkgs.gruvbox-plus-icons;
  #     darkName = "Gruvbox-Plus-Dark";
  #     lightName = "Gruvbox-Plus-Light";
  #   in
  #   lib.mkIf (!osConfig.dendrix.isWSL) {
  #     stylix.icons = {
  #       enable = true;
  #       package = iconPackage;
  #       dark = darkName;
  #       light = lightName;
  #     };

  #     # Keep dconf in sync for GTK4/libadwaita if Stylix doesn't already set it
  #     dconf.settings."org/gnome/desktop/interface".icon-theme = lib.mkDefault darkName;
  #   };
  # Dropkick stylix and TODO: make our own defenition
}
