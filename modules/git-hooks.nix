{ inputs, ... }:
{
  imports = [
    inputs.git-hooks-nix.flakeModule
  ];

  perSystem = { pkgs, ... }: {
    pre-commit = {
      check.enable = true;
      settings = {
        enable = true;
        package = pkgs.prek;
        hooks = {
          # Nix
          deadnix.enable = true;
          statix.enable = true;
          nixfmt.enable = true;

          # YAML
          check-yaml.enable = true;

          # Markdown
          rumdl.enable = true;

          # Git & repo files (.gitattributes, line endings, conflicts, etc.)
          editorconfig-checker.enable = true;
          end-of-file-fixer.enable = true;
          trim-trailing-whitespace.enable = true;
          mixed-line-endings.enable = true;
          check-merge-conflicts.enable = true;
          check-case-conflicts.enable = true;
        };
      };
    };
  };
}
