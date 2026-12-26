{ config, ... }:
let
  flakeConfig = config;
in
{
  flake.wrappers.tealdeer =
    { wlib, ... }:
    {
      imports = [ wlib.wrapperModules.tealdeer ];

      settings = {
        updates = {
          auto_update = true;
          auto_update_interval_hours = 720; # weekly
        };

        display = {
          compact = false;
          use_pager = true;
        };

        # tealdeer only accepts named ANSI colours here (not hex);
        # the terminal's ANSI palette already carries the dendrix scheme.
        style.command_name.foreground = "red";
        style.example_text.foreground = "green";
        style.example_code.foreground = "blue";
        style.example_variable.foreground = "blue";
        style.example_variable.underline = true;
      };
    };

  flake.modules.homeManager.tealdeer =
    { ... }:
    {
      imports = [ flakeConfig.flake.wrappers.tealdeer.install ];

      wrappers.tealdeer.enable = true;
    };
}
