# Git configuration aspect
{ config, ... }:
let
  flakeConfig = config;
  inherit (config.identity) git;
in
{
  flake.wrappers.git =
    {
      pkgs,
      wlib,
      ...
    }:
    let
      c = flakeConfig.dendrix.colors;
      polarity = flakeConfig.dendrix.base24Meta.polarity or "dark";
    in
    {
      imports = [ wlib.wrapperModules.git ];

      runtimePkgs = [
        pkgs.git-lfs
        pkgs.delta
      ];

      settings = {
        user = {
          inherit (git) name email;
        };
        init.defaultBranch = "main";
        pull.rebase = true;
        push.autoSetupRemote = true;
        fetch.prune = true;
        rebase.autoStash = true;
        rerere.enabled = true;
        column.ui = "auto";
        branch.sort = "-committerdate";
        tag.sort = "version:refname";
        core.pager = "delta";
        interactive.diffFilter = "delta --color-only";
        merge.conflictstyle = "zdiff3";
        diff = {
          colorMoved = "default";
          algorithm = "histogram";
        };
        delta = {
          navigate = true;
          dark = polarity == "dark";
          light = polarity == "light";
          side-by-side = true;
          line-numbers = true;
          hyperlinks = true;
          syntax-theme = "base16";
          file-style = "bold #${c.base0D}";
          file-decoration-style = "#${c.base0D} ul";
          hunk-header-style = "file line-number syntax";
          hunk-header-decoration-style = "#${c.base02} box";
          line-numbers-left-style = "#${c.base03}";
          line-numbers-right-style = "#${c.base03}";
          line-numbers-minus-style = "#${c.base08}";
          line-numbers-plus-style = "#${c.base0B}";
          line-numbers-zero-style = "#${c.base03}";
          minus-emph-style = "bold #${c.base00} #${c.base08}";
          plus-emph-style = "bold #${c.base00} #${c.base0B}";
          whitespace-error-style = "#${c.base00} #${c.base08}";
        };
        filter.lfs = {
          clean = "git-lfs clean -- %f";
          smudge = "git-lfs smudge -- %f";
          process = "git-lfs filter-process";
          required = true;
        };
      };
    };

  flake.modules.homeManager.git = {
    imports = [
      flakeConfig.flake.wrappers.git.install
    ];

    wrappers.git.enable = true;
  };
}
