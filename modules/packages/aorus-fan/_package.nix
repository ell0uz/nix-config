{
  lib,
  rustPlatform,
  makeDesktopItem,
  copyDesktopItems,
  makeWrapper,
  kmod,
}:
let
  desktopItem = makeDesktopItem {
    name = "aorus-fan";
    desktopName = "AORUS Fan & Thermal Control";
    comment = "Borderless Rust TUI for AORUS laptop fan curves, Intel PCH thermals, and battery limits";
    exec = "pkexec aorus-fan";
    icon = "utilities-system-monitor";
    terminal = true;
    categories = [
      "System"
      "Settings"
    ];
  };
in
rustPlatform.buildRustPackage {
  pname = "aorus-fan";
  version = "0.2.0";

  src = lib.cleanSource ./.;

  # Generate Cargo.lock on a host with cargo (`cargo generate-lockfile`),
  # then replace lib.fakeHash with the hash reported by `nix build .#aorus-fan`.
  cargoHash = lib.fakeHash;

  nativeBuildInputs = [
    copyDesktopItems
    makeWrapper
  ];
  desktopItems = [ desktopItem ];

  postInstall = ''
    wrapProgram $out/bin/aorus-fan \
      --prefix PATH : "${lib.makeBinPath [ kmod ]}"

    mkdir -p $out/share/polkit-1/actions $out/share/doc/aorus-fan
    cp ${./config.example.toml} $out/share/doc/aorus-fan/config.example.toml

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
  '';

  meta = {
    description = "Borderless Rust Ratatui fan, thermal, Intel PCH, charging, and KEY_PROG2 controller for Gigabyte/AORUS laptops";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "aorus-fan";
  };
}
