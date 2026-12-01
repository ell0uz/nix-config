{
  flake.modules.homeManager.gh =
    { osConfig, lib, ... }:
    {
      programs.gh.enable = true;

      home.persistence."/persist" =
        lib.mkIf (osConfig.dendrix.hasImpermanence && !osConfig.dendrix.isWSL)
          {
            directories = [ ".config/gh" ];
          };
    };
}
