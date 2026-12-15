{
  flake.modules.homeManager.umbriel =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.dendrix.umbriel;
      hasHiDPI = lib.any (out: (out.scale or 1) > 1) (lib.attrValues cfg.outputs);
    in
    {
      # https://docs.noctalia.dev/umbriel
      programs.umbriel.settings = {
        include.optional.files = [
          # TODO: Swap with stylix in the future
          "~/.config/umbriel/noctalia.toml"
        ];
        # https://docs.noctalia.dev/umbriel/general
        general = {
          autostart = [ "noctalia" ];
          xwayland = true;
          # True on 1080p (scale <= 1), automatically false if any monitor scales > 1
          xwayland_native_resolution = lib.mkDefault (!hasHiDPI);
          xwayland_xsettings = true;
          xwayland_primary_output = lib.mkDefault "eDP-1";
          nvidia_sync_workaround = true;
          attach_model_dialogs = true;
        };
        output = cfg.outputs;
      };
    };
}
