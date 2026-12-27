{ config, ... }: {
  flake.wrappers.noctalia = {
    settings.wallpaper = {
      enabled = false;
      directory = "/home/${config.identity.userName}/Pictures/Wallpapers";
      transition = [
        "honeycomb"
        "pixel"
        "stripes"
      ];
      transition_on_startup = true;
    };
  };
}
