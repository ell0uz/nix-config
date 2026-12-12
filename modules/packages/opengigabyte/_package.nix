{
  lib,
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
}:
stdenv.mkDerivation (_finalAttrs: {
  pname = "opengigabyte";
  version = "0-unstable-2026-12-05";

  src = fetchFromGitHub {
    owner = "ell0uz";
    repo = "opengigabyte";
    rev = "85b52269e16adb7dffaca20b7f083257918dfa50";
    hash = "sha256-bro4pHtj+msvMzykFeSAwKrJOoTv7d+r2ijkHYW26Ac=";
  };

  nativeBuildInputs = kernel.moduleBuildDependencies;

  # Patch hardcoded FHS paths in udev helper scripts if present
  postPatch = ''
    # NixOS expects udev files in $out/lib/udev rather than /usr/lib/udev
    substituteInPlace Makefile \
      --replace-warn "/usr/lib/udev" "/lib/udev"

    # Point the udev rule's RUN helper to its Nix store path
    substituteInPlace install_files/udev/99-gigabyte.rules \
      --replace-warn "gigabyte_mount" "${placeholder "out"}/lib/udev/gigabyte_mount"
  '';

  makeFlags = kernelModuleMakeFlags ++ [
    "KERNELDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
  ];

  installPhase = ''
    runHook preInstall

    # Install and sign the kernel module via Kbuild so NixOS's cmd_sign
    # (kmodigest) signs it with the kernel key and creates the .ko.cer file
    make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
      M=$(pwd)/driver \
      INSTALL_MOD_PATH=$out \
      ${lib.escapeShellArgs kernelModuleMakeFlags} \
      modules_install

    # Install udev rules ($out/lib/udev/rules.d/99-gigabyte.rules) and helper script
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
