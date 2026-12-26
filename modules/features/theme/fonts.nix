{
  flake.modules.nixos.fonts =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      dendrix.fonts = lib.mkDefault {
        serif = {
          package = pkgs.noto-fonts;
          name = "Noto Serif";
        };
        sansSerif = {
          package = pkgs.inter;
          name = "Inter";
        };
        monospace = {
          package = pkgs.nerd-fonts.jetbrains-mono;
          name = "JetBrainsMono Nerd Font";
        };
        emoji = {
          package = pkgs.callPackage ./_apple-emoji-linux.nix { };
          name = "Apple Color Emoji";
        };
        packages = [ pkgs.noto-fonts-cjk-sans ];
        sizes = {
          applications = 10;
          terminal = 10;
          popups = 10;
          desktop = 10;
        };
      };

      fonts.packages = lib.unique (
        map (r: config.dendrix.fonts.${r}.package) [
          "serif"
          "sansSerif"
          "monospace"
          "emoji"
        ]
        ++ config.dendrix.fonts.packages
      );

      fonts.fontconfig.defaultFonts = {
        serif = [ config.dendrix.fonts.serif.name ];
        sansSerif = [ config.dendrix.fonts.sansSerif.name ];
        monospace = [ config.dendrix.fonts.monospace.name ];
        emoji = [ config.dendrix.fonts.emoji.name ];
      };
    };
}
