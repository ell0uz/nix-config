{
  flake.modules.homeManager.brave-origin =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.brave-origin = {
        enable = true;
        dictionaries = [
          pkgs.hunspellDictsChromium.en_US
        ];
      };
    };
}
