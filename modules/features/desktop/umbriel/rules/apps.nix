{
  flake.wrappers.umbriel = {
    settings.window_rule = [
      {
        match = {
          app_id = "^steam$";
          title = "^(Friends List|Steam Settings|Sign in to Steam|Special Offers|Create or select new Steam library folder)$";
        };
        default_floating = true;
      }
      {
        match = {
          app_id = "^(steam_app_.*|gamescope)$";
        };
        tearing = true;
      }
      {
        match = {
          app_id = "^io\\.github\\.benjamimgois\\.goverlay$";
        };
        default_floating = true;
        default_floating_size_px = {
          width = 1100;
          height = 760;
        };
      }
    ];
  };
}
