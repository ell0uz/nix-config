{
  # https://docs.noctalia.dev/umbriel
  flake.modules.homeManager.umbriel =
    { lib, ... }:
    {
      # https://docs.noctalia.dev/umbriel/general
      programs.umbriel.settings.general = {
        autostart = [ "noctalia" ];
        show_cheatsheet = false;
        xwayland = true;
        xwayland_xsettings = true;
        # I'm on 1080P so I am fine but made it default, just in case
        xwayland_primary_output = lib.mkDefault "eDP-1";
        nvidia_sync_workaround = true;
        focus_on_activate = true;
        # No dialog finding hassle
        attach_modal_dialogs = true;
      };
    };
}
