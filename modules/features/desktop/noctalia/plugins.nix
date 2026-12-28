{
  flake.wrappers.noctalia = {
    settings.plugins = {
      auto_update = "none";
      enabled = [
        "noctalia/kaomoji"
        "noctalia/mpvpaper"
        "ycf/mawaqit"
        "aristides/udiskie"
        "imkruma/cookie-clock"
        "tjswysqh-afk/zellij-provider"
        "dotnetrob/cat"
        "rylos/rbw-enhanced"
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
