{
  flake.wrappers.noctalia = {
    settings.widget = {
      audio_visualizer = {
        bands = 10;
        color_1 = "tertiary";
        color_2 = "secondary";
        width = 128;
        actions = {
          left = "exec footclient -e sh -c cava";
        };
      };
      bar = {
        capsule_padding = 0;
        dynamicIcon = true;
        font_family = "IBM Plex Sans";
        font_scale = 0.5;
        font_weight = 700;
        hidePrayerName = true;
        showElapsed = true;
        show_glyph = false;
        type = "ycf/mawaqit:bar";
      };
      battery = {
        display_mode = "graphic";
        hide_when_full = true;
        scale = 0.75;
        show_glyph = false;
      };
      cat = {
        cat_size = 25;
        show_cpu_percent = true;
        type = "dotnetrob/cat:cat";
      };
      clock = {
        anchor = true;
        capsule_border = "secondary";
        capsule_fill = "secondary";
        color = "on_primary";
        icon_color = "on_primary";
        actions = {
          left = "panel-open launcher";
          right = "panel-open control-center";
        };
      };
      media = {
        capsule_fill = "tertiary";
        capsule_padding = 5;
        hide_when_idle = true;
        rotate_album_art = true;
        show_glyph = false;
      };
      network = {
        scale = 0.75;
        show_label = false;
      };
      privacy = {
        hide_inactive = true;
        inactive_color = "on_surface_variant";
      };
      tray = {
        capsule_padding = 7;
        colorize_icons = true;
        peek = true;
      };
      workspaces = {
        focused_color = "secondary_container";
        hide_when_empty = true;
        occupied_color = "primary_container";
        scale = 1.2;
        show_glyph = false;
        show_icons = false;
        style = "focus_hint";
      };
    };
  };
}
