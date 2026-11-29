{
  flake.modules.homeManager.nh = { osConfig, ... }: {
    programs.nh = {
      enable = true;
      flake = "/home/${osConfig.dendrix.userName}/nixos-config";
    };
  };
}
