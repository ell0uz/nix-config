{
  flake.wrappers.umbriel = {
    settings = {
      input = {
        middle_click_paste = false;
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
