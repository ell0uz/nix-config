let
  loginBox = {
    box_height = 196.0;
    box_width = 810.0;
    rotation = 0.0;
    type = "login_box";
    settings = {
      background_color = "surface_container";
      background_opacity = 0.88;
      background_radius = 12.0;
      center_password_text = false;
      input_opacity = 1.0;
      input_radius = 6.0;
      layout = "regular";
      show_caps_lock = true;
      show_keyboard_layout = true;
      show_login_button = true;
      show_media = true;
      show_media_controls = true;
      show_password_reveal = true;
      show_session_buttons = true;
      show_unlock_hint = true;
      show_weather = true;
    };
  };
in
{
  flake.wrappers.noctalia = {
    settings.lockscreen.transition = [
      "honeycomb"
      "pixel"
      "stripes"
    ];

    settings.lockscreen_widgets = {
      enabled = true;
      grid = {
        cell_size = 16;
        major_interval = 4;
        visible = true;
      };
      schema_version = 2;
      widget = {
        "lockscreen-login-box@WL-1" = loginBox // {
          cx = 476.0;
          cy = 852.0;
          output = "WL-1";
          placement_height = 1034.0;
          placement_width = 951.0;
        };
        "lockscreen-login-box@eDP-1" = loginBox // {
          cx = 960.0;
          cy = 898.0;
          output = "eDP-1";
          placement_height = 1080.0;
          placement_width = 1920.0;
        };
      };
      widget_order = [
        "lockscreen-login-box@eDP-1"
        "lockscreen-login-box@WL-1"
      ];
    };
  };
}
