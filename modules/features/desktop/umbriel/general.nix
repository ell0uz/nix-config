{
  lib,
  self,
  ...
}:
{
  # https://docs.noctalia.dev/umbriel
  flake.wrappers.umbriel =
    { pkgs, ... }:
    let
      noctaliaExe = lib.getExe' self.packages.${pkgs.stdenv.hostPlatform.system}.noctalia "noctalia";
      footExe = (lib.getExe' self.packages.${pkgs.stdenv.hostPlatform.system}.foot "foot") + " -s";
    in
    {
      includeOptional = [
        "~/.config/umbriel/noctalia.toml"
      ];

      # https://docs.noctalia.dev/umbriel/general
      settings.general = {
        autostart = lib.mkDefault [
          noctaliaExe
          footExe
        ];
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

  flake.modules.nixos.umbriel =
    { config, ... }:
    {
      config = lib.mkIf (!config.dendrix.isWSL) {
        wrappers.umbriel.settings.general.autostart = [
          "noctalia"
          "foot -s"
        ];
      };
    };
}
