{
  flake.modules.nixos.intel-graphics =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    lib.mkIf config.dendrix.hasIntel {
      services.xserver.videoDrivers = [ "modesetting" ];

      hardware.graphics = {
        enable = true;
        enable32Bit = true;
        extraPackages = with pkgs; [
          # Required for modern Intel GPUs (Xe iGPU and ARC)
          intel-media-driver # VA-API (iHD) userspace
          vpl-gpu-rt # oneVPL (QSV) runtime

          # Optional:
          libvdpau-va-gl # Only if you must run VDPAU-only apps
        ];
      };

      environment.sessionVariables = {
        LIBVA_DRIVER_NAME = "iHD"; # Prefer the modern iHD backend
      };

      # May help if FFmpeg/VAAPI/QSV init fails (esp. on Arc with i915):
      hardware.enableRedistributableFirmware = true;
      boot.kernelParams = [
        "i915.enable_guc=3"
        # Prevent atomic update hangs in Intel Wayland on battery
        "i915.enable_psr=0"
      ];
    };
}
