{
  flake.modules.homeManager.umbriel = {
    # https://docs.noctalia.dev/umbriel/appearance
    programs.umbriel.settings.appearance = {
      border_width = 2;
      corner_radius = 0;
      prefer_no_csd = true;
      drag_opacity = 0.75;
      opaque_fullscreen = true;
      blur = {
        enabled = true;
        client_requests = true;
        optimized = true;
        passes = 2;
        radius = 5;
        # TODO: Try different noise values
        noise = 0.4;
        brightness = 0.9;
        saturation = 1.1;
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
