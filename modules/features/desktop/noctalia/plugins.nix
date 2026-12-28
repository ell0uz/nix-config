{
  flake.wrappers.noctalia = {
    settings.plugins = {
      auto_update = "none";
      enabled = [
        "noctalia/kaomoji"
        "ycf/mawaqit"
        "aristides/udiskie"
        "imkruma/cookie-clock"
        "tjswysqh-afk/zellij-provider"
        "dotnetrob/cat"
        "rylos/rbw-enhanced"
        "weinguyen/procmon"
      ];
    };

    settings.plugin_settings = {
      "ycf/mawaqit" = {
        city = "Fergana";
        country = "UZ";
        twelveHourFormat = true;
      };
    };
  };
}
