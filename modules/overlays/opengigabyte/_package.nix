# modules/overlays/opengigabyte/default.nix
{
  lib,
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
  openssl,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "opengigabyte";
  # These drivers commonly have better patches or fixes in the master branch
  version = "1-unstable";

  src = fetchFromGitHub {
    owner = "blmhemu";
    repo = "opengigabyte";
    rev = "649e50b641794f71402164ee0e0ca70b8fb035bb";
    hash = "sha256-43Qiw0fVOjdqb0pclBRk1SzwSnLfJ5HgfU/9NEQetYE="; # Replace with actual hash
  };

  nativeBuildInputs = kernel.moduleBuildDependencies ++ [ openssl ];

  # Point to the kernel build directory and the driver source directory
  makeFlags = kernelModuleMakeFlags ++ [
    "KERNELDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "DRIVERDIR=$(PWD)/driver"
  ];

  installPhase = ''
    runHook preInstall

    # 1. Install the kernel modules using the packaging target
    make driver_install_packaging DESTDIR=$out

    # 2. Sign the generated modules and install the certificates
    # The module names are gigabytekbd, gigabytemouse, gigabytefirefly, gigabytecore
    for module in gigabytekbd gigabytemouse gigabytefirefly gigabytecore; do
      # Generate a temporary key and cert for signing
      openssl req -x509 -newkey rsa:2048 -nodes -days 36500 \
        -keyout key.pem -out cert.pem \
        -subj "/CN=nixos-opengigabyte/" >/dev/null 2>&1

      # Sign the module
      ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build/scripts/sign-file \
        sha512 key.pem cert.pem $out/lib/modules/${kernel.modDirVersion}/kernel/drivers/hid/$module.ko

      # Install the certificate alongside the module
      install -Dm444 cert.pem $out/lib/modules/${kernel.modDirVersion}/kernel/drivers/hid/$module.ko.cer
    done

    # 3. Install the udev rules
    make udev_install DESTDIR=$out

    runHook postInstall
  '';

  meta = {
    description = "Kernel driver for Gigabyte devices (DKMS-variant)";
    homepage = "https://github.com/blmhemu/opengigabyte";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ ]; # Add your handle if you want
  };
})
