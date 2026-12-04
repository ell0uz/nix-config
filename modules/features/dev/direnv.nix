{
  flake.modules.homeManager.direnv = { lib, osConfig, ... }: {
    programs.direnv = {
      enable = true;
      silent = true;
      nix-direnv.enable = true;
    };

    home.persistence."/persist" =
      lib.mkIf osConfig.dendrix.hasImpermanence
        {
          directories = [
            ".local/share/direnv"
          ];
        };
  };
}
