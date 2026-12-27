{
  flake.wrappers.umbriel = {
    settings.window_rule = [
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
      {
        match = {
          app_id = "^com\\.dec05eba\\.gpu_screen_recorder$";
        };
        default_floating = true;
        default_floating_size_px = {
          width = 760;
          height = 560;
        };
        blur = false;
      }
      {
        match = {
          app_id = "^gpu-screen-recorder-notification$";
        };
        default_floating = true;
        default_focused = false;
        default_pinned = true;
        blur = false;
        default_position = {
          x = 16;
          y = 16;
          anchor = "top_right";
        };
      }
      {
        match = {
          app_id = "^com\\.gabm\\.satty$";
        };
        default_floating = true;
        default_floating_size_px = {
          width = 1280;
          height = 800;
        };
      }
      {
        match = {
          app_id = "^org\\.localsend\\.localsend_app$";
        };
        default_floating = true;
        default_floating_size_px = {
          width = 900;
          height = 640;
        };
      }
    ];
  };
}
