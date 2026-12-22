{ inputs, ... }:
{
  flake.modules.homeManager.nick =
    { osConfig, ... }:
    {
      imports = [ inputs.self.homeManagerModules.nick ];

      programs.nick = {
        enable = true;
        settings.defaults = {
          host = osConfig.dendrix.hostname;
          repo_root = "/home/${osConfig.dendrix.userName}/nix-config";
        };
      };
    };
}
