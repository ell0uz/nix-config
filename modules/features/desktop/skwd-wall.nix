{ inputs, ... }: {
  flake.modules.nixos.skwd-wall =
    { lib, config, ... }:
    {
      imports = [ inputs.skwd-wall.nixosModules.default ];
      config = lib.mkIf (!config.dendrix.isWSL) {
        services.skwd-deck.enable = true;
      };
    };
}
