{
  flake.modules.homeManager.umbriel = {
    # Shared blur rule first, then per-terminal opacity (unfocused before is_focused),
    # then floating live-blur override.
    programs.umbriel.settings.window_rule = [
      {
        match = {
          app_id = "^(kitty|foot)$";
        };
        opacity = 0.93;
      }
      {
        match = {
          app_id = "^(kitty|foot)$";
          is_focused = true;
        };
        opacity = 1;
      }
    ];
  };
}
