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
  version = "0.2.1-unstable";

  src = fetchFromGitHub {
    owner = "tangalbert919";
    repo = "gigabyte-laptop-wmi";
    rev = "0fe01a8b836122b75479a0e20d579e7414be61b5";
    hash = "sha256-K9a9Q72fZuRB+nsoHmWFmO/c/TNSAh4+SCtE/zJMTVc=";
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
