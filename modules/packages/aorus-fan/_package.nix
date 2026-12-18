{
  lib,
  bash,
  kmod,
  python3,
  makeDesktopItem,
  copyDesktopItems,
  runCommand,
}:
let
  pythonEnv = python3.withPackages (ps: [
    ps.evdev
    ps.rich
  ]);

  desktopItem = makeDesktopItem {
    name = "aorus-fan";
    desktopName = "AORUS Fan & Thermal Control";
    comment = "Control AORUS laptop fan profiles, curves, thermal target, and battery limits";
    exec = "pkexec aorus-fan";
    icon = "utilities-system-monitor";
    terminal = true;
    categories = [
      "System"
      "Settings"
    ];
  };
in
runCommand "aorus-fan"
  {
    nativeBuildInputs = [ copyDesktopItems ];
    desktopItems = [ desktopItem ];
    meta = {
      description = "Fan, thermal target, charging, and KEY_PROG2 hotkey controller for Gigabyte/AORUS laptops";
      license = lib.licenses.mit;
      platforms = lib.platforms.linux;
      mainProgram = "aorus-fan";
    };
  }
  ''
    mkdir -p $out/bin $out/libexec $out/share/polkit-1/actions $out/share/applications

    cp ${./aorus-fan.py} $out/libexec/aorus-fan.py
    substituteInPlace $out/libexec/aorus-fan.py \
      --replace-fail "@selfBin@" "$out/bin/aorus-fan" \
      --replace-fail "@modprobe@" "${lib.getExe' kmod "modprobe"}" \
      --replace-fail "@pkexec@" "/run/wrappers/bin/pkexec"

    cat > $out/bin/aorus-fan <<EOF
    #!${bash}/bin/bash
    exec ${pythonEnv}/bin/python3 $out/libexec/aorus-fan.py "\$@"
    EOF
    chmod +x $out/bin/aorus-fan

    cat > $out/bin/aorus-fan-hotkey <<EOF
    #!${bash}/bin/bash
    exec ${pythonEnv}/bin/python3 ${./aorus-fan-hotkey.py} $out/bin/aorus-fan "\$@"
    EOF
    chmod +x $out/bin/aorus-fan-hotkey

    cp ${desktopItem}/share/applications/aorus-fan.desktop $out/share/applications/aorus-fan.desktop
    substituteInPlace $out/share/applications/aorus-fan.desktop \
      --replace-fail "Exec=pkexec aorus-fan" "Exec=/run/wrappers/bin/pkexec $out/bin/aorus-fan"

    cat > $out/share/polkit-1/actions/org.aorus.fan.policy <<EOF
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE policyconfig PUBLIC
     "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN"
     "http://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
    <policyconfig>
      <action id="org.aorus.fan.exec">
        <description>Control AORUS laptop fan, thermal, and battery settings</description>
        <message>Authentication is required to adjust AORUS laptop hardware settings.</message>
        <defaults>
          <allow_any>auth_admin</allow_any>
          <allow_inactive>auth_admin</allow_inactive>
          <allow_active>auth_admin_keep</allow_active>
        </defaults>
        <annotate key="org.freedesktop.policykit.exec.path">$out/bin/aorus-fan</annotate>
        <annotate key="org.freedesktop.policykit.exec.allow_gui">false</annotate>
      </action>
    </policyconfig>
    EOF
  ''
