{ config, ... }:
{
  flake.hydraJobs = {
    opengigabyte = config.flake.packages.x86_64-linux.opengigabyte;
    aorus-laptop = config.flake.packages.x86_64-linux.aorus-laptop;
    aorus-mux = config.flake.packages.x86_64-linux.aorus-mux;
    aorus-fan = config.flake.packages.x86_64-linux.aorus-fan;
    devshell = config.flake.devShells.x86_64-linux.default;
    winpooter = config.flake.nixosConfigurations.winpooter.config.system.build.toplevel;
    umbreon = config.flake.nixosConfigurations.umbreon.config.system.build.toplevel;
  };
}
