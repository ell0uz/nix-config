# Kanata kernel-level keyboard remapper (Caps Lock -> Esc, Right Alt tap=M1 / hold=RAlt)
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
              caps ralt
            )

            (defalias
              ;; Tap Right Alt -> M1 (left click); hold (or press another key) -> normal Right Alt
              ralt-m1 (tap-hold-press 180 1000 mlft ralt)
            )

            (deflayer base
              esc  @ralt-m1
            )
          '';
        };
      };
    };
}
