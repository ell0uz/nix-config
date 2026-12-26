{ config, ... }:
let
  c = config.dendrix.colors;
in
{
  flake.wrappers.umbriel = {
    # https://docs.noctalia.dev/umbriel/appearance
    settings = {
      appearance = {
        border_width = 1;
        corner_radius = 0;
        prefer_no_csd = true;
        drag_opacity = 0.75;
        opaque_fullscreen = true;
        blur = {
          enabled = true;
          client_requests = true;
          optimized = true;
          passes = 3;
          radius = 10;
          # TODO: Try different noise values
          noise = 0.05;
          brightness = 1.0;
          saturation = 1.1;
          contrast = 0.89;
        };
        shadow = {
          enabled = true;
          softness = 10;
          offset_x = 2;
          offset_y = 2;
        };
      };

      colors = {
        background = "#${c.base00}";
        text_primary = "#${c.base05}";
        text_muted = "#${c.base03}";
        accent_primary = "#${c.base0D}";
        accent_secondary = "#${c.base0A}";
        warning = "#${c.base0A}";
        error = "#${c.base08}";
        insert_hint = "#${c.base0C}80";
        backdrop = "#${c.base00}";
        shadow = "#0000007F";

        border = {
          focused = "#${c.base0D}";
          unfocused = "#${c.base02}";
          outer = "#${c.base01}";
        };

        overview = {
          background_tint = "#${c.base00}30";
          workspace_background = "#${c.base00}44";
          badge = "#${c.base0D}";
        };

        tab_bar = {
          background = "#${c.base01}";
          text = "#${c.base03}";
          active = "#${c.base0D}";
          active_text = "#${c.base00}";
          active_unfocused = "#${c.base02}";
          active_unfocused_text = "#${c.base05}";
          urgent = "#${c.base08}";
          urgent_text = "#${c.base00}";
        };
      };
    };
  };
}
