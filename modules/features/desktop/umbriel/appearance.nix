{
  flake.modules.homeManager.umbriel = {
    # https://docs.noctalia.dev/umbriel/appearance
    programs.umbriel.settings.appearance = {
      border_width = 1;
      corner_radius = 0;
      prefer_no_csd = true;
      drag_opacity = 0.75;
      opaque_fullscreen = true;
      blur = {
        enabled = true;
        client_requests = true;
        optimized = true;
        passes = 3;
        radius = 10;
        # TODO: Try different noise values
        noise = 0.05;
        brightness = 1.0;
        saturation = 1.1;
        contrast = 0.89;
      };
      shadow = {
        enabled = true;
        softness = 10;
        offset_x = 2;
        offset_y = 2;
      };
    };
  };
}
