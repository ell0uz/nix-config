{
  flake.wrappers.noctalia = {
    settings.audio.enable_overdrive = true;

    settings.battery.warning_threshold = 21;

    settings.bluetooth.connection_notifications = true;

    settings.dock.radius = 0;

    settings.location.address = "Ferghana, Uzbekistan";

    settings.nightlight = {
      enabled = true;
      temperature_night = 4300;
    };

    settings.osd = {
      background_opacity = 0.45;
      position = "bottom_center";
    };
  };
}
