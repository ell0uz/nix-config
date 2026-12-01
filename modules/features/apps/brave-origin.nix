{
  flake.modules.homeModules.brave-origin = { config, lib, ... }: lib.mkIf (!config.dendrix.isWSL) {
    programs.brave-origin = {
      enable = true;
    };
  };
}
