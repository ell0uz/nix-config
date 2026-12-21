{
  flake.wrappers.umbriel = {
    settings = {
      input = {
        focus.follows_mouse = "sloppy";
        touchpad = {
          tap = true;
          natural_scroll = true;
          accel_profile = "flat";
          disable_while_typing = true;
        };
      };
    };
  };
}
