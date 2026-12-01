let
  presets = [
    "catppuccin-powerline"
  ];
in
{
  flake.modules.nixos.shell = {
    # Use fish for default shell
    programs = {
      fish.enable = true;
      starship = {
        enable = true;
        # Works best with fish
        transientPrompt.enable = true;
        inherit presets;
      };
    };
  };

  flake.modules.homeManager.shell =
    { osConfig, lib, ... }:
    {
      programs = {
        fish.enable = true;
        starship = {
          enable = true;
          # Works best with fish
          enableTransience = true;
          inherit presets;
        };
      };

      home.persistence."/persist" =
        lib.mkIf (osConfig.dendrix.hasImpermanence && !osConfig.dendrix.isWSL)
          {
            directories = [ ".local/share/fish" ];
          };
    };
}
