{ config, lib, ... }:
let
  flakeConfig = config;
  inherit (config.identity) git;

  renderPager =
    c: polarity: [
      "delta"
      (if polarity == "light" then "--light" else "--dark")
      "--side-by-side"
      "--line-numbers"
      "--navigate"
      "--hyperlinks"
      "--syntax-theme=base16"
      "--file-style=bold #${c.base0D}"
      "--file-decoration-style=#${c.base0D} ul"
      "--hunk-header-style=file line-number syntax"
      "--hunk-header-decoration-style=#${c.base02} box"
      "--line-numbers-left-style=#${c.base03}"
      "--line-numbers-right-style=#${c.base03}"
      "--line-numbers-minus-style=#${c.base08}"
      "--line-numbers-plus-style=#${c.base0B}"
      "--line-numbers-zero-style=#${c.base03}"
      "--minus-emph-style=bold #${c.base00} #${c.base08}"
      "--plus-emph-style=bold #${c.base00} #${c.base0B}"
      "--whitespace-error-style=#${c.base00} #${c.base08}"
    ];
in
{
  flake.wrappers.jujutsu =
    {
      pkgs,
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.jujutsu ];

      runtimePkgs = [ pkgs.delta ];

      settings = {
        user = {
          inherit (git) name email;
        };
        ui = {
          diff-formatter = ":git";
          pager = lib.mkDefault (
            renderPager flakeConfig.dendrix.colors (flakeConfig.dendrix.base24Meta.polarity or "dark")
          );
        };
      };
    };

  flake.modules.homeManager.jujutsu =
    { osConfig, ... }:
    {
      imports = [
        flakeConfig.flake.wrappers.jujutsu.install
      ];

      wrappers.jujutsu = {
        enable = true;
        settings.ui.pager = renderPager osConfig.dendrix.colors (
          osConfig.dendrix.base24Meta.polarity or "dark"
        );
      };
    };
}
