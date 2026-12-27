{
  flake.wrappers.noctalia = {
    settings.calendar = {
      account.personal_google.type = "google";
      enabled = true;
      refresh_minutes = 100;
    };

    settings.control_center = {
      calendar = {
        show_events_location = true;
        show_week_numbers = true;
      };
      width = 1000;
    };
  };
}
