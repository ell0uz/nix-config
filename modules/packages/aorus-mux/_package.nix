{
  lib,
  rustPlatform,
  makeDesktopItem,
  copyDesktopItems,
  makeWrapper,
  kmod,
  pciutils,
  systemd,
}:
let
  desktopItem = makeDesktopItem {
    name = "aorus-mux";
    desktopName = "AORUS GPU MUX Switch";
    comment = "Borderless Rust TUI to switch between Intel MSHybrid and NVIDIA dGPU-only graphics";
    exec = "pkexec aorus-mux";
    icon = "video-display";
    terminal = true;
    categories = [
      "System"
      "Settings"
    ];
  };
in
rustPlatform.buildRustPackage {
  pname = "aorus-mux";
  version = "0.2.0";

  src = lib.cleanSource ./.;

  # Generate Cargo.lock on a host with cargo (`cargo generate-lockfile`),
  # then replace lib.fakeHash with the hash reported by `nix build .#aorus-mux`.
  cargoHash = lib.fakeHash;

  nativeBuildInputs = [
    copyDesktopItems
    makeWrapper
  ];
  desktopItems = [ desktopItem ];

  postInstall = ''
    wrapProgram $out/bin/aorus-mux \
      --prefix PATH : "${
        lib.makeBinPath [
          kmod
          pciutils
          systemd
        ]
      }"

    mkdir -p $out/share/polkit-1/actions $out/share/doc/aorus-mux
    cp ${./config.example.toml} $out/share/doc/aorus-mux/config.example.toml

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
  '';

  meta = {
    description = "Borderless Rust Ratatui hardware GPU MUX switcher for Gigabyte AORUS 15P KC laptops";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "aorus-mux";
  };
}
