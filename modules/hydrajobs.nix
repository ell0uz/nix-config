{ config, ... }:
{
  flake.hydraJobs = {
    inherit (config.flake.packages.x86_64-linux)
      wlr-which-key
      noctalia
      kitty
      umbriel
      xdg-desktop-portal-umbriel
      opengigabyte
      aorus-laptop
      aorus-mux
      aorus-fan
      ;
    devshell = config.flake.devShells.x86_64-linux.default;
    winpooter = config.flake.nixosConfigurations.winpooter.config.system.build.toplevel;
    umbreon = config.flake.nixosConfigurations.umbreon.config.system.build.toplevel;
  };
}
