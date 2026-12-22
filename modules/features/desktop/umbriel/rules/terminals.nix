{
  flake.wrappers.umbriel = {
    # Unfocused rules must precede is_focused overrides for each terminal.
    settings.window_rule = [
      {
        match = {
          app_id = "^kitty$";
        };
        blur = true;
        blur_ignore_alpha = 0.1;
        blur_client_requests = false;
        opacity = 0.7;
      }
      {
        match = {
          app_id = "^kitty$";
          is_focused = true;
        };
        blur = true;
        blur_ignore_alpha = 0.1;
        blur_client_requests = false;
        opacity = 0.9;
      }
      {
        match = {
          app_id = "^foot$";
        };
        blur = true;
        blur_ignore_alpha = 0.1;
        blur_client_requests = false;
        opacity = 0.65;
      }
      {
        match = {
          app_id = "^foot$";
          is_focused = true;
        };
        blur = true;
        blur_ignore_alpha = 0.1;
        blur_client_requests = false;
        opacity = 0.8;
      }
    ];
  };
}
