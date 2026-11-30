{ inputs, ... }:
{
  imports = [ inputs.treefmt-nix.flakeModule ];

  perSystem.treefmt = { pkgs, ... }: {
    projectRootFile = "flake.nix";
    programs = {
      # markdown
      rumdl-check.enable = true;
      rumdl-format.enable = true;
      # yaml
      yamllint.enable = true;
      yamlfmt.enable = true;
      # shell
      shfmt.enable = true;
      # nix
      statix.enable = true;
      deadnix.enable = true;
      nixfmt = {
        enable = true;
        package = pkgs.nixfmt-rs;
      };
      # typos
      typos = {
        enable = true;
        configFile = "typos.toml";
      };
    };
    settings.excludes = [ "flake.lock" ];
  };
}
