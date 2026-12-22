{
  flake.wrappers.umbriel = {
    settings = {
      # TODO: Separate configurations across
      # Note: [[x]] = { x = [{ x = y; }]; }
      window_rule = [
        {
          blur = false;
        }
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
        {
          match = {
            app_id = "^dev.noctalia.Noctalia$";
          };
          default_floating = true;
          default_floating_size_px = {
            width = 1020;
            height = 900;
          };
        }
        {
          match = {
            app_id = "^dev.noctalia.UmbrielSharePicker$";
          };
          default_floating = true;
          default_floating_size_px = {
            width = 800;
            height = 600;
          };
        }
        {
          match = {
            app_id = "^dev.noctalia.UmbrielShortcuts$";
          };
          default_floating = true;
          default_floating_size_px = {
            width = 940;
            height = 640;
          };
        }
        {
          match = {
            title = "^(Picture-in-Picture|Picture in picture)$";
          };
          default_floating = true;
          default_maximize = false;
          default_position = {
            x = 20;
            y = 20;
            anchor = "bottom_right";
          };
          # Uncomment both to keep focus on your current window when Picture-in-Picture opens or requests activation.
          # default_focused = false;
          # focus_on_activate = false;
        }
        {
          match = {
            title = "^notificationtoasts_.+_desktop";
          };
          default_position = {
            x = 0;
            y = 0;
            anchor = "bottom_right";
          };
          default_focused = false;
          default_pinned = true;
        }
      ];
      layer_rule = [
        {
          match = {
            namespace = "^noctalia-(bar-[^\"]+|notification|dock|panel|attached-panel|osd|desktop-widget-[^\"]*)$";
          };
          blur = true;
          blur_ignore_alpha = 0.4;
          blur_popups = true;
        }
        {
          match = {
            namespace = "^noctalia-(notification|dock|panel|attached-panel|osd)$";
          };
          blur_optimized = false;
        }
      ];
    };
  };
}
