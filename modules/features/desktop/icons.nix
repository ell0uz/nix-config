# modules/features/desktop/icons.nix
{
  flake.modules.homeManager.icons =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      iconPackage = pkgs.gruvbox-plus-icons;
      iconName = "Gruvbox-Plus-Dark"; # or "Gruvbox-Plus-Light"
    in
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = [ iconPackage ];

      gtk = {
        enable = true;
        iconTheme = {
          package = iconPackage;
          name = iconName;
        };
      };

      # GTK4 / libadwaita apps read gsettings directly
      dconf.settings."org/gnome/desktop/interface".icon-theme = iconName;
    };
}
