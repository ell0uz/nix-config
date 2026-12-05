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
    buildInputs = (old.buildInputs or [ ]) ++ [ bash ];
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
