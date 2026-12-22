_: {
  flake.modules.nixos.stylix =
    { lib, pkgs, ... }:
    let
      schemesDir = "${pkgs.base16-schemes}/share/themes";
      apple-emoji-linux = pkgs.callPackage ./_apple-emoji-linux.nix { };
    in
    {
      # TODO: Disable autoEnable on stylix to prevent bugs
      stylix = {
        enable = true;
        polarity = lib.mkDefault "dark";
        base16Scheme = lib.mkDefault "${schemesDir}/gruvbox-dark-hard.yaml";
        opacity.terminal = 0.82;
        targets.plymouth.enable = false;
        fonts = {
          serif = {
            package = pkgs.ibm-plex;
            name = "IBM Plex Sans";
          };

          sansSerif = {
            package = pkgs.ibm-plex; # or pkgs.inter / pkgs.dm-sans
            name = "IBM Plex Sans";
          };

          monospace = {
            package = pkgs.nerd-fonts.jetbrains-mono;
            name = "JetBrainsMono Nerd Font";
          };

          emoji = {
            package = apple-emoji-linux;
            name = "Apple Color Emoji";
          };
        };
        homeManagerIntegration = {
          autoImport = true;
          followSystem = true;
        };
      };

      specialisation.light.configuration = {
        stylix = {
          polarity = lib.mkForce "light";
          base16Scheme = lib.mkForce "${schemesDir}/gruvbox-light-hard.yaml";
        };
      };
      specialisation.dark.configuration = {
        stylix = {
          polarity = lib.mkForce "dark";
          base16Scheme = lib.mkForce "${schemesDir}/gruvbox-dark-hard.yaml";
        };
      };
    };

  flake.modules.homeManager.stylix = {
    # Icons defined in desktop/icons.nix
    # Cursor defined in desktop/cursor.nix
    # Add targets when needed
  };
}
