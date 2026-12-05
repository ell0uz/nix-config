{
  lib,
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
  openssl,
}:
stdenv.mkDerivation (_finalAttrs: {
  pname = "opengigabyte";
  version = "1.0.2-unstable";

  src = fetchFromGitHub {
    owner = "ell0uz";
    repo = "opengigabyte";
    rev = "2627ad3d2cd60443bfa5333f9aba0ef8abead633";
    hash = "sha256-0XaksE1vXS7jtTDCTTEyJYgALeVQ35AEbBFEKkPSrlE=";
  };

  nativeBuildInputs = kernel.moduleBuildDependencies ++ [ openssl ];

  # Patch hardcoded FHS paths in udev helper scripts if present
  postPatch = ''
    substituteInPlace Makefile \
      --replace-warn "/usr/lib/udev" "/lib/udev"

    substituteInPlace install_files/udev/99-gigabyte.rules \
    --replace-warn "gigabyte_mount" "${placeholder "out"}/lib/udev/gigabyte_mount"
  '';

  makeFlags = kernelModuleMakeFlags ++ [
    "KERNELDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "MODULEDIR=/lib/modules/${kernel.modDirVersion}/kernel/drivers/hid"
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/lib/modules/${kernel.modDirVersion}/kernel/drivers/hid"

    # 1. Install kernel modules
    make driver_install_packaging DESTDIR="$out" \
      MODULEDIR="/lib/modules/${kernel.modDirVersion}/kernel/drivers/hid"

    # 2. Generate signing key once and sign built modules
    openssl req -x509 -newkey rsa:2048 -nodes -days 36500 \
      -keyout key.pem -out cert.pem \
      -subj "/CN=nixos-opengigabyte/" >/dev/null 2>&1

    for module in "$out/lib/modules/${kernel.modDirVersion}/kernel/drivers/hid"/*.ko; do
      "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build/scripts/sign-file" \
        sha512 key.pem cert.pem "$module"
      install -Dm444 cert.pem "$module.cer"
    done

    # 3. Install udev rules into $out/lib/udev/rules.d
    make udev_install DESTDIR="$out"

    runHook postInstall
  '';

  meta = {
    description = "Kernel driver for Gigabyte devices (DKMS-variant)";
    homepage = "https://github.com/ell0uz/opengigabyte";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
  };
})
