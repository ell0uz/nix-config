{
  lib,
  replaceVars,
  bash,
  gum,
  coreutils,
  kmod,
  python3,
  makeDesktopItem,
  copyDesktopItems,
  runCommand,
}:
let
  aorusFanScript =
    (replaceVars ./aorus-fan.sh {
      gum = lib.getExe gum;
      cat = lib.getExe' coreutils "cat";
      mkdir = lib.getExe' coreutils "mkdir";
      rm = lib.getExe' coreutils "rm";
      sleep = lib.getExe' coreutils "sleep";
      stty = lib.getExe' coreutils "stty";
      modprobe = lib.getExe' kmod "modprobe";
    }).overrideAttrs
      (old: {
        name = "aorus-fan";
        dir = "bin";

        nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
          copyDesktopItems
        ];

        buildInputs = (old.buildInputs or [ ]) ++ [
          bash
        ];

        desktopItems = [
          (makeDesktopItem {
            name = "aorus-fan";
            desktopName = "AORUS Fan & Thermal Control";
            comment = "Control AORUS laptop fan profiles, curves, thermal target, and battery limits";
            exec = "sudo aorus-fan";
            icon = "utilities-system-monitor";
            terminal = true;
            categories = [
              "System"
              "Settings"
            ];
          })
        ];

        postInstall = (old.postInstall or "") + ''
          chmod +x $out/bin/aorus-fan
        '';
      });

  pythonEnv = python3.withPackages (ps: [ ps.evdev ]);
in
runCommand "aorus-fan"
  {
    nativeBuildInputs = [ ];
    meta = {
      description = "Fan, thermal target, charging, and KEY_PROG2 hotkey controller for Gigabyte/AORUS laptops";
      license = lib.licenses.mit;
      platforms = lib.platforms.linux;
      mainProgram = "aorus-fan";
    };
  }
  ''
    mkdir -p $out/bin $out/share
    cp ${aorusFanScript}/bin/aorus-fan $out/bin/aorus-fan
    chmod +x $out/bin/aorus-fan
    if [ -d "${aorusFanScript}/share" ]; then
      cp -r ${aorusFanScript}/share/* $out/share/
    fi

    cat > $out/bin/aorus-fan-hotkey <<EOF
    #!${bash}/bin/bash
    exec ${pythonEnv}/bin/python3 ${./aorus-fan-hotkey.py} $out/bin/aorus-fan "\$@"
    EOF
    chmod +x $out/bin/aorus-fan-hotkey
  ''
