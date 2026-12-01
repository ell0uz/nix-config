{
  flake.modules.homeModules.brave-origin =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      programs.brave-origin = {
        enable = true;
        dictionaries = [
          pkgs.hunspellDictsChromium.en_US
        ];
      };
    };
}
