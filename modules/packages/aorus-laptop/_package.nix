{
  lib,
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
}:
stdenv.mkDerivation (_finalAttrs: {
  pname = "aorus-laptop";
  # Pinned to master: the driver only tags releases occasionally
  # and the fixes for recent kernels land on master in between.
  version = "0.2.0-unstable-2026-12-12";

  src = fetchFromGitHub {
    owner = "ell0uz";
    repo = "gigabyte-laptop-wmi";
    rev = "90a591d9d035721279e347a23fec87f7767340a7";
    hash = "sha256-1KrAC94W5V25BjrLIWzYwrSawgaCbHjwEON24VmavpI=";
  };

  nativeBuildInputs = kernel.moduleBuildDependencies;

  # Upstream Makefile only understands KDIR, and defaults it to the running kernel.
  makeFlags = kernelModuleMakeFlags ++ [
    "KDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
  ];

  installPhase = ''
    runHook preInstall
    make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
      M=$(pwd) \
      INSTALL_MOD_PATH=$out \
      ${lib.escapeShellArgs kernelModuleMakeFlags} \
      modules_install
    runHook postInstall
  '';

  meta = {
    description = "Kernel driver for the Gigabyte Aero/AORUS embedded controller (fan and charge control)";
    homepage = "https://github.com/tangalbert919/gigabyte-laptop-wmi";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ theaninova ];
  };
})
