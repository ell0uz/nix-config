{
  flake.modules.homeManager.umbriel = {
    programs.umbriel.settings = {
      input.keyboard.numlock_toggle = true;
      # https://docs.noctalia.dev/umbriel/layout
      layout = {
        mode = "dwindle"; # "scrolling", "dwindle", "master", or "stacking".
        gap = 4;
        # Umbriel has a single gap setting; 1px struts on top of gap=4 approximates Hyprland gaps_out=5
        struts = {
          left = 1;
          right = 1;
          top = 1;
          bottom = 1;
        };
        dwindle = {
          preserve_split = true;
        };
        extent_presets = [
          0.333
          0.5
          0.667
        ];

        # What a tiled or stacking window's own maximize button does: "column" uses
        # normal layout maximize; "edges" fills the usable area without struts, gaps,
        # or borders. The window-toggle-maximize action is unaffected.
        # client_maximize = "column"
      };
      hot_corners = {
        top_left = {
          enabled = true;
          delay_ms = 500;
          action = "overview-open";
        };
      };
    };
  };
}
