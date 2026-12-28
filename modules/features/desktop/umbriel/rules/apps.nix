{
  flake.wrappers.umbriel = {
    settings.window_rule = [
      {
        match = {
          app_id = "^[Ll]ibre[Ww]olf$";
        };
        opacity = 0.9;
        blur = true;
      }
      {
        match = {
          app_id = "^(com\\.discord\\.libdiscord|discord-phoenix|discord)$";
        };
        opacity = 0.9;
        blur = true;
      }
    ];
  };
}
