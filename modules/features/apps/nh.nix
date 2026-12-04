{
  flake.modules.homeManager.nh =
    { osConfig, lib, ... }:
    {
      programs.nh = {
        enable = true;
        flake = "/home/${osConfig.dendrix.userName}/nix-config";
      };

      home.persistence."/persist" =
        lib.mkIf osConfig.dendrix.hasImpermanence
          {
            directories = [ "nix-config" ];
          };
    };
}
