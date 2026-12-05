{
  lib,
  replaceVars,
  bash,
  gum,
  coreutils,
  pciutils,
  systemd,
  gnugrep,
  kmod,
  makeDesktopItem,
  copyDesktopItems,
}:
(replaceVars ./aorus-mux.sh {
  gum = lib.getExe gum;
  tr = lib.getExe' coreutils "tr";
  lspci = lib.getExe' pciutils "lspci";
  grep = lib.getExe gnugrep;
  systemctl = lib.getExe' systemd "systemctl";
  modprobe = lib.getExe' kmod "modprobe";
}).overrideAttrs
  (old: {
    name = "aorus-mux";
    dir = "bin";

    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
      copyDesktopItems
    ];

    buildInputs = (old.buildInputs or [ ]) ++ [
      bash
    ];

    desktopItems = [
      (makeDesktopItem {
        name = "aorus-mux";
        desktopName = "AORUS GPU MUX Switch";
        comment = "Switch between Intel MSHybrid and NVIDIA dGPU-only graphics";
        exec = "sudo aorus-mux";
        icon = "video-display";
        terminal = true;
        categories = [
          "System"
          "Settings"
        ];
      })
    ];

    postInstall = (old.postInstall or "") + ''
      chmod +x $out/bin/aorus-mux
    '';

    meta = {
      description = "Hardware GPU MUX switcher for Gigabyte AORUS 15P KC laptops";
      license = lib.licenses.mit;
      platforms = lib.platforms.linux;
      mainProgram = "aorus-mux";
    };
  })
