{ inputs, ... }: {
  flake.modules.nixos.skwd-wall =
    { lib, config, ... }:
    {
      imports = [ inputs.skwd-wall.nixosModules.default ];
      config = lib.mkIf (!config.dendrix.isWSL) {
        services.skwd-deck.enable = true;
      };
    };
  flake.modules.homeManager.skwd-wall = {
    home.persistence."/persist" = {
      directories = [
        ".config/skwd-wall-v2"
        ".local/share/skwd-wall-v2"
        ".cache/skwd-wall-v2"
      ];
    };
  };
}
