{
  flake.wrappers.umbriel = {
    settings.window_rule = [
      {
        match = {
          app_id = "^(com\\.discord\\.libdiscord|discord-phoenix|discord)$";
        };
        opacity = 0.9;
      }
      {
        match = {
          app_id = "^(Spotify)$";
        };
        opacity = 0.9;
      }
    ];
  };
}
