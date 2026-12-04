{
  flake.modules.homeManager.gh =
    { osConfig, lib, ... }:
    {
      programs.gh.enable = true;

      home.persistence."/persist" =
        lib.mkIf osConfig.dendrix.hasImpermanence
          {
            directories = [ ".config/gh" ];
          };
    };
}
