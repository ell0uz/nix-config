{
  flake.wrappers.noctalia = {
    settings.bar.default = {
      background_opacity = 0.45;
      capsule = true;
      capsule_border_width = 2.0;
      capsule_padding = 10.0;
      capsule_radius = 0;
      end = [
        "network"
        "cat"
        "tray"
        "battery"
        "workspaces"
      ];
      font_family = "JetBrainsMono NF";
      margin_ends = "0%";
      padding = 10;
      position = "left";
      radius = 0;
      scale = 1.45;
      shadow = false;
      start = [
        "bar"
        "privacy"
        "media"
        "audio_visualizer"
      ];
      thickness = 55;
    };
  };
}
