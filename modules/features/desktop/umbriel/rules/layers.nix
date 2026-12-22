{
  flake.modules.homeManager.umbriel = {
    programs.umbriel.settings.layer_rule = [
      {
        match = {
          namespace = "^noctalia-(bar-[^\"]+|notification|dock|panel|attached-panel|osd|desktop-widget-[^\"]*)$";
        };
        blur = true;
        blur_ignore_alpha = 0.4;
        blur_popups = true;
        blur_optimized = false;
      }
      {
        match = {
          namespace = "^noctalia-(notification|dock|panel|attached-panel|osd)$";
        };
        blur_optimized = false;
      }
    ];
  };
}
