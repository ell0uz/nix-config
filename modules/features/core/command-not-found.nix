{ inputs, ... }: {
  flake.modules.homeManager.command-not-found = {
    imports = [ inputs.nix-index-database.homeModules.default ];
    programs.nix-index.enable = true;
  };
}
