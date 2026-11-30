{
  lib,
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
  openssl,
}:
stdenv.mkDerivation (_finalAttrs: {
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

  nativeBuildInputs = kernel.moduleBuildDependencies ++ [ openssl ];

  # Upstream Makefile only understands KDIR, and defaults it to the running kernel.
  makeFlags = kernelModuleMakeFlags ++ [
    "KDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
  ];

  installPhase = ''
    runHook preInstall

    # Generate a temporary signing key and certificate
    openssl req -x509 -newkey rsa:2048 -nodes -days 36500 \
      -keyout key.pem -out cert.pem \
      -subj "/CN=nixos-aorus-laptop/" >/dev/null 2>&1

    # Sign the compiled module using the kernel's sign-file script
    ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build/scripts/sign-file \
      sha512 key.pem cert.pem aorus-laptop.ko

    # Install the module and the certificate to the correct location
    install -Dm444 aorus-laptop.ko $out/lib/modules/${kernel.modDirVersion}/extra/aorus-laptop.ko
    install -Dm444 cert.pem $out/lib/modules/${kernel.modDirVersion}/extra/aorus-laptop.ko.cer

    runHook postInstall
  '';

  meta = {
    description = "Kernel driver for the Gigabyte Aero/AORUS embedded controller (fan and charge control)";
    homepage = "https://github.com/tangalbert919/gigabyte-laptop-wmi";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
    # Thanks Theaninova
    maintainers = with lib.maintainers; [ theaninova ];
  };
})
