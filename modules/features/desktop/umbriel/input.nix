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
          disable_while_typing = false;
          gestures = {
            three_finger = {
              up = "workspaces";
              down = "workspaces";
              left = "workspaces";
              right = "workspaces";
            };
            four_finger = {
              up = "overview";
              down = "overview_spread";
              left = "workspaces";
              right = "workspaces";
            };
          };
        };
      };
    };
  };
}
