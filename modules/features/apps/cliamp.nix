{ inputs, ... }: {
  flake.modules.homeManager.cliamp = { pkgs, ... }: {
    home.packages = [
      inputs.cliamp.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };
}
