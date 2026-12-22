{
  flake.modules.homeManager.umbriel = {
    # Docs: https://docs.noctalia.dev/umbriel/animation
    #
    # Final hybrid setup: preserves your Hyprland-ported curves/timings (where
    # speed * 100 = duration_ms), uses a smoother glide on `windows_move` to
    # soften sibling-close reflow seams, drops the non-existent `overview_spread`
    # key, and calms `overview` to a slower 500ms settle.
    programs.umbriel.settings.animation = {
      enabled = true;

      beziers = {
        # Fast launch with a long, soft settle (Hyprland emphasizedDecel).
        emphasizedDecel = [
          0.05
          0.7
          0.1
          1.0
        ];
        # Steep initial deceleration for wide workspace slides.
        menu_decel = [
          0.1
          1.0
          0.0
          1.0
        ];
        # Even glide for tiling reflows; reduces two-phase "fill then expand"
        # seams when a sibling window closes.
        moveGlide = [
          0.16
          1.0
          0.3
          1.0
        ];
        # Subtle ~8% overshoot for overview enter/exit; much calmer than 1.35.
        # Swap to [ 0.22 1.0 0.36 1.0 ] if you want zero bounce.
        overviewSoft = [
          0.25
          1.08
          0.5
          1.0
        ];
        # Unused by default (kept here for quick swapping):
        # emphasizedAccel = [ 0.3 0.0 0.8 0.15 ];
        # menu_accel = [ 0.52 0.03 0.72 0.08 ];
        # standardDecel = [ 0.0 0.0 0.0 1.0 ];
        # stall = [ 1.0 (-0.1) 0.7 0.85 ];
      };

      # Window open: 300ms pop-in from 80% scale; fade-in is folded in automatically.
      windows_in = {
        enabled = true;
        duration_ms = 300;
        curve = "emphasizedDecel";
        style = "popin";
        scale = 0.8;
      };

      # Window close: 200ms pop-out from 90% scale; fade-out is folded in automatically.
      windows_out = {
        enabled = true;
        duration_ms = 200;
        curve = "emphasizedDecel";
        style = "popin";
        scale = 0.9;
      };

      # Tiling reflows & moves
      windows_move = {
        enabled = true;
        curve = "spring:1,900";
      };

      # Border transitions: long 1000ms sweep (may trail rapid focus changes).
      border = {
        enabled = true;
        duration_ms = 1000;
        curve = "emphasizedDecel";
      };

      # Keep disabled with Noctalia shell so Noctalia owns surface animations
      # without double-animating or conflicting curves.
      layers = {
        enabled = false;
      };

      # Workspace slide: 700ms using menu_decel.
      workspaces = {
        enabled = true;
        duration_ms = 700;
        curve = "menu_decel";
        style = "slide";
      };

      # Scratchpad toggle: single show/hide fade (no separate out duration or
      # vertical slide style like Hyprland's specialWorkspace).
      scratchpad = {
        enabled = true;
        duration_ms = 280;
        curve = "emphasizedDecel";
      };

      # Overview enter/exit
      overview = {
        enabled = true;
        duration_ms = 320;
        curve = "overviewSoft";
      };

      # Hyprland zoomFactor (3, standardDecel) has no documented Umbriel animation event.
    };
  };
}
