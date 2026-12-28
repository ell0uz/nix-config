{
  flake.wrappers.noctalia = {
    settings.plugins = {
      auto_update = "none";
      enabled = [
        "noctalia/kaomoji"
        "noctalia/bitwarden"
        "ycf/mawaqit"
        "aristides/udiskie"
        "imkruma/cookie-clock"
        "tjswysqh-afk/zellij-provider"
        "dotnetrob/cat"
        "weinguyen/procmon"
      ];
    };

    settings.plugin_settings = {
      "ycf/mawaqit" = {
        city = "Fergana";
        country = "UZ";
        twelveHourFormat = true;
      };
      "weinguyen/procmon" = {
        panel_position = "auto";
      };
    };
  };
}
