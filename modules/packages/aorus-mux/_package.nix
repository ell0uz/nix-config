{
  lib,
  bash,
  pciutils,
  systemd,
  kmod,
  python3,
  makeDesktopItem,
  copyDesktopItems,
  runCommand,
}:
let
  pythonEnv = python3.withPackages (ps: [ ps.rich ]);

  desktopItem = makeDesktopItem {
    name = "aorus-mux";
    desktopName = "AORUS GPU MUX Switch";
    comment = "Switch between Intel MSHybrid and NVIDIA dGPU-only graphics";
    exec = "pkexec aorus-mux";
    icon = "video-display";
    terminal = true;
    categories = [
      "System"
      "Settings"
    ];
  };
in
runCommand "aorus-mux"
  {
    nativeBuildInputs = [ copyDesktopItems ];
    desktopItems = [ desktopItem ];
    meta = {
      description = "Hardware GPU MUX switcher for Gigabyte AORUS 15P KC laptops";
      license = lib.licenses.mit;
      platforms = lib.platforms.linux;
      mainProgram = "aorus-mux";
    };
  }
  ''
    mkdir -p $out/bin $out/libexec $out/share/applications $out/share/polkit-1/actions

    cp ${./aorus-mux.py} $out/libexec/aorus-mux.py
    substituteInPlace $out/libexec/aorus-mux.py \
      --replace-fail "@selfBin@" "$out/bin/aorus-mux" \
      --replace-fail "@modprobe@" "${lib.getExe' kmod "modprobe"}" \
      --replace-fail "@lspci@" "${lib.getExe' pciutils "lspci"}" \
      --replace-fail "@systemctl@" "${lib.getExe' systemd "systemctl"}" \
      --replace-fail "@pkexec@" "/run/wrappers/bin/pkexec"

    cat > $out/bin/aorus-mux <<EOF
    #!${bash}/bin/bash
    exec ${pythonEnv}/bin/python3 $out/libexec/aorus-mux.py "\$@"
    EOF
    chmod +x $out/bin/aorus-mux

    cp ${desktopItem}/share/applications/aorus-mux.desktop $out/share/applications/aorus-mux.desktop
    substituteInPlace $out/share/applications/aorus-mux.desktop \
      --replace-fail "Exec=pkexec aorus-mux" "Exec=/run/wrappers/bin/pkexec $out/bin/aorus-mux"

    cat > $out/share/polkit-1/actions/org.aorus.mux.policy <<EOF
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE policyconfig PUBLIC
     "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN"
     "http://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
    <policyconfig>
      <action id="org.aorus.mux.exec">
        <description>Switch AORUS laptop hardware GPU MUX</description>
        <message>Authentication is required to switch the hardware GPU MUX.</message>
        <defaults>
          <allow_any>auth_admin</allow_any>
          <allow_inactive>auth_admin</allow_inactive>
          <allow_active>auth_admin_keep</allow_active>
        </defaults>
        <annotate key="org.freedesktop.policykit.exec.path">$out/bin/aorus-mux</annotate>
        <annotate key="org.freedesktop.policykit.exec.allow_gui">false</annotate>
      </action>
    </policyconfig>
    EOF
  ''
