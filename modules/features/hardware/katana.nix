# Kanata kernel-level keyboard remapper (Caps Lock -> Esc, toggleable Alt -> M1 gaming layer)
{
  flake.modules.nixos.kanata =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      services.kanata = {
        enable = true;
        keyboards.default = {
          extraDefCfg = "process-unmapped-keys yes";
          config = ''
            (defsrc
              caps lalt ralt
            )

            ;; Default layer: Caps Lock -> Esc, normal Left Alt, Right Alt toggles gaming mode
            (deflayer base
              esc  lalt (layer-switch gaming)
            )

            ;; Gaming layer: Left Alt -> M1 (left click), Right Alt returns to base layer
            (deflayer gaming
              esc  mlft (layer-switch base)
            )
          '';
        };
      };
    };
}
