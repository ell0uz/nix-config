{ config, ... }: {
  flake.wrappers.noctalia = {
    settings.shell = {
      circular_avatar = false;
      corner_radius_scale = 0.0;
      font_family = "IBM Plex Sans";
      lang = "en";
      launch_apps_as_systemd_services = true;
      launcher = {
        category_icons_only = true;
        compact = true;
        layout = "simple";
        show_app_actions = true;
      };
      panel = {
        clipboard_position = "auto";
        control_center_placement = "floating";
        launcher_position = "auto";
        open_near_click_control_center = true;
        open_near_click_launcher = true;
        open_near_click_session = true;
        open_near_click_wallpaper = true;
        polkit_position = "auto";
        session_placement = "floating";
        transparency_mode = "glass";
        wallpaper_placement = "floating";
      };
      panel_anchor_bar = "default";
      password_style = "random";
      polkit_agent = true;
      screen_time_enabled = true;
      screenshot.directory = "/home/${config.identity.userName}/Pictures/Screenshots";
      avatar_path = "/home/${config.identity.userName}/.face.png";
      pipe_command = "satty -f -";
      pipe_to_command = true;
      settings_expand_all_groups = true;
      umbriel_audio_provider_enabled = true;
      umbriel_overview_type_to_launch_enabled = true;
    };
  };
}
