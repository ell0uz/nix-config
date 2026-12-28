let
  baseLoginBox = {
    rotation = 0.0;
    type = "login_box";
    settings = {
      background_color = "surface_container";
      background_opacity = 0.88;
      background_radius = 12.0;
      center_password_text = false;
      input_opacity = 1.0;
      input_radius = 6.0;
      show_caps_lock = true;
      show_keyboard_layout = true;
      show_login_button = true;
      show_media = true;
      show_media_controls = true;
      show_password_reveal = true;
      show_unlock_hint = true;
      show_weather = true;
    };
  };
in
{
  flake.wrappers.noctalia = {
    settings.lockscreen = {
      blurred_desktop = true;
      transition = [
        "honeycomb"
        "pixel"
      ];
    };

    settings.lockscreen_widgets = {
      enabled = true;
      schema_version = 2;
      widget_order = [
        "lockscreen-login-box@eDP-1"
        "lockscreen-login-box@WL-1"
        "lockscreen-widget-0000000000000001"
      ];

      grid = {
        cell_size = 16;
        major_interval = 4;
        visible = true;
      };

      widget = {
        "lockscreen-login-box@WL-1" = baseLoginBox // {
          box_height = 196.0;
          box_width = 810.0;
          cx = 461.98504638671875;
          cy = 880.0155029296875;
          output = "WL-1";
          placement_height = 1068.0;
          placement_width = 923.0;
          settings = baseLoginBox.settings // {
            layout = "regular";
            show_session_buttons = true;
          };
        };

        "lockscreen-login-box@eDP-1" = baseLoginBox // {
          box_height = 70.0;
          box_width = 400.0;
          cx = 960.0;
          cy = 898.0;
          output = "eDP-1";
          placement_height = 1080.0;
          placement_width = 1920.0;
          settings = baseLoginBox.settings // {
            layout = "compact";
            show_session_buttons = false;
          };
        };

        "lockscreen-widget-0000000000000001" = {
          box_height = 288.0;
          box_width = 592.0;
          cx = 958.5;
          cy = 535.5;
          output = "eDP-1";
          placement_height = 1080.0;
          placement_width = 1920.0;
          rotation = 0.0;
          type = "clock";
          settings = {
            background = false;
            font_family = "JetBrainsMono NF";
          };
        };
      };
    };
  };
}
