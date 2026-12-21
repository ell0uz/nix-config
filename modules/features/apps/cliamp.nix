{ inputs, ... }: {
  flake.modules.homeManager.cliamp = { pkgs, ... }: {
    # TODO: Turn it into wrapped package
    home.packages = [
      inputs.cliamp.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };
}
