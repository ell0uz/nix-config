{ config, lib, ... }:
let
  b24 = import ../../../_lib/dendrix-base24.nix { inherit lib; };

  renderColors =
    c:
    let
      isLight = (c.polarity or "dark") == "light";
      ink =
        bg:
        "#${
          b24.bestInk bg [
            c.base00
            c.base07
          ]
        }";
    in
    {
      background = "#${c.base00}";
      text_primary = "#${if isLight then c.base06 else c.base04}";
      text_muted = "#${if isLight then c.base04 else c.base02}";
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
        text = "#${if isLight then c.base04 else c.base02}";
        active = "#${c.base0D}";
        active_text = ink c.base0D;
        active_unfocused = "#${c.base02}";
        active_unfocused_text = "#${if isLight then c.base06 else c.base04}";
        urgent = "#${c.base08}";
        urgent_text = ink c.base08;
      };
    };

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
          noise = 0.008;
          brightness = 0.8;
          saturation = 1.1;
          contrast = 1;
        };
        shadow = {
          enabled = true;
          softness = 10;
          offset_x = 2;
          offset_y = 2;
        };
      };

      colors = lib.mapAttrsRecursive (_: lib.mkDefault) (renderColors config.dendrix.colors);
    };
  };

  flake.modules.nixos.umbriel =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      wrappers.umbriel.settings.colors = renderColors config.dendrix.colors;
    };
}
