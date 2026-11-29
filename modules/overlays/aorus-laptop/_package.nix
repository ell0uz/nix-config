{
  lib,
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "aorus-laptop";
  # Pinned to master: the driver only tags releases occasionally (0.2.0, Jul 2026)
  # and the fixes for recent kernels land on master in between.
  version = "0.2.0-unstable";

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

  # Upstream has no install target, but the kernel's own `modules_install` target
  # works for out-of-tree modules and properly generates the .ko.cer file required
  # by recent NixOS kernels for module signing.
  installTargets = [ "modules_install" ];
  installFlags = [ "INSTALL_MOD_PATH=$(out)" ];

  meta = {
    description = "Kernel driver for the Gigabyte Aero/AORUS embedded controller (fan and charge control)";
    homepage = "https://github.com/tangalbert919/gigabyte-laptop-wmi";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
    # Thanks Theaninova
    maintainers = with lib.maintainers; [ theaninova ];
  };
})
