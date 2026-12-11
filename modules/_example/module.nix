{
  # This _example directory is skipped by import-tree. Copy the relevant
  # definition into modules/features/<area>/<name>.nix and rename my-feature.
  # Keep both classes only if the feature should be installed in both places.
  flake.modules.homeManager.my-feature = { pkgs, ... }: {
    home.packages = [ pkgs.hello ];
  };

  flake.modules.nixos.my-feature = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.hello ];
  };
}
