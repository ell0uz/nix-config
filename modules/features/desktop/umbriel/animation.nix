{
  flake.wrappers.umbriel = {
    # https://docs.noctalia.dev/umbriel/animation
    # Ported from Hyprland (speed is in 100ms units, so duration_ms = speed * 100).
    settings.animation = {
      enabled = true;

      beziers = {
        emphasizedDecel = [
          0.05
          0.7
          0.1
          1.0
        ];
        menu_decel = [
          0.1
          1.0
          0.0
          1.0
        ];
        # Unused by default (kept here for quick swapping):
        # emphasizedAccel = [ 0.3 0.0 0.8 0.15 ];
        # menu_accel = [ 0.52 0.03 0.72 0.08 ];
        # standardDecel = [ 0.0 0.0 0.0 1.0 ];
        # stall = [ 1.0 (-0.1) 0.7 0.85 ];
      };

      # Hyprland windowsIn (3, emphasizedDecel, popin 80%) + fadeIn (folded in automatically)
      windows_in = {
        enabled = true;
        duration_ms = 300;
        curve = "emphasizedDecel";
        style = "popin";
        scale = 0.8;
      };

      # Hyprland windowsOut (2, emphasizedDecel, popin 90%) + fadeOut (folded in automatically)
      windows_out = {
        enabled = true;
        duration_ms = 200;
        curve = "emphasizedDecel";
        style = "popin";
        scale = 0.9;
      };

      # Hyprland windowsMove (3, emphasizedDecel, slide) — Umbriel handles position tracking without a style key
      windows_move = {
        enabled = true;
        duration_ms = 300;
        curve = "emphasizedDecel";
      };

      # Hyprland border (10, emphasizedDecel)
      border = {
        enabled = true;
        duration_ms = 1000;
        curve = "emphasizedDecel";
      };

      # Keep disabled with Noctalia shell (Noctalia animates its own surfaces).
      # Hyprland layersIn/layersOut (2.7 / 2.4) & fadeLayersIn/fadeLayersOut have no separate in/out events here.
      layers = {
        enabled = false;
      };

      # Hyprland workspaces (7, menu_decel, slide)
      workspaces = {
        enabled = true;
        duration_ms = 700;
        curve = "menu_decel";
        style = "slide";
      };

      # Closest match for Hyprland specialWorkspaceIn (2.8, emphasizedDecel, slidevert).
      # Umbriel has a single show/hide fade (no separate specialWorkspaceOut 120ms/emphasizedAccel or slidevert).
      scratchpad = {
        enabled = true;
        duration_ms = 280;
        curve = "emphasizedDecel";
      };

      # Hyprland zoomFactor (3, standardDecel) has no documented Umbriel animation event.
    };
  };
}
