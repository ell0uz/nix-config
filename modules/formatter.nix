{ inputs, ... }:
{
  imports = [ inputs.treefmt-nix.flakeModule ];

  perSystem.treefmt = { pkgs, ... }: {
    projectRootFile = "flake.nix";
    programs = {
      # justfile
      just.enable = true;
      # markdown
      rumdl-check.enable = true;
      rumdl-format.enable = true;
      # github actions
      actionlint.enable = true;
      # yaml
      yamlfmt.enable = true;
      # shell
      shellcheck.enable = true;
      shfmt.enable = true;
      # nix
      statix.enable = true;
      deadnix.enable = true;
      nixfmt = {
        enable = true;
        package = pkgs.nixfmt-rs;
      };
      # python
      ruff-check.enable = true;
      ruff-format.enable = true;
      # typos
      typos = {
        enable = true;
        configFile = "typos.toml";
      };
      # toml
      toml-sort.enable = true;
    };
    settings.excludes = [ "flake.lock" ];
  };
}
