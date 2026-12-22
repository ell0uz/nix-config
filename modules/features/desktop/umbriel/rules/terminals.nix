{
  flake.wrappers.umbriel = {
    # Shared blur rule first, then per-terminal opacity (unfocused before is_focused),
    # then floating live-blur override.
    settings.window_rule = [
      {
        match = {
          app_id = "^(kitty|foot)$";
        };
        blur = true;
        blur_ignore_alpha = 0.1;
        blur_client_requests = false;
      }
      {
        match = {
          app_id = "^(kitty|foot)$";
        };
        opacity = 0.65;
      }
      {
        match = {
          app_id = "^(kitty|foot)$";
          is_focused = true;
        };
        opacity = 0.8;
      }
      {
        match = {
          app_id = "^(kitty|foot)$";
          is_floating = true;
        };
        blur_optimized = false;
      }
    ];
  };
}
