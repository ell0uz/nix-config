{ config, ... }:
{
  flake.hydraJobs = {
    devshell = config.flake.devShells.x86_64-linux.default;
    # winpooter = config.flake.nixosConfigurations.winpooter.config.system.build.toplevel;
    umbreon = config.flake.nixosConfigurations.umbreon.config.system.build.toplevel;
  };
}
