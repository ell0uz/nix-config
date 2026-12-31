{
  flake.modules.nixos.power =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      # This will save you money and possibly your life:
      services = {
        thermald.enable = true;

        logind = {
          settings = {
            Login = {
              HandleLidSwitch = "suspend-then-hibernate";
              HandleLidSwitchDocked = "lock";
              HandlePowerKey = "suspend";
              HandleSuspendKey = "suspend-then-hibernate";
            };
          };
        };

        power-profiles-daemon.enable = false;

        tlp = {
          enable = true;
          pd.enable = true;
          settings = {
            TLP_ENABLE = 1;
            TLP_AUTO_SWITCH = 2;

            # --- CPU / HWP (intel_pstate active mode) ---
            CPU_ENERGY_PERF_POLICY_ON_AC = "balance_performance";
            CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_power";
            CPU_ENERGY_PERF_POLICY_ON_SAVE = "power";

            PLATFORM_PROFILE_ON_AC = "performance";
            PLATFORM_PROFILE_ON_BAT = "balanced";
            PLATFORM_PROFILE_ON_SAVE = "low-power";

            NMI_WATCHDOG = 0;

            # --- Dual NVMe (ADATA FALCON + SX8200PNP; APST native) ---
            DISK_DEVICES = "nvme0n1 nvme1n1";
            DISK_IDLE_SECS_ON_AC = 0;
            DISK_IDLE_SECS_ON_BAT = 2;
            DISK_IOSCHED = "keep keep";

            # --- PCIe ASPM & Runtime PM ---
            PCIE_ASPM_ON_AC = "default";
            PCIE_ASPM_ON_BAT = "powersupersave";
            PCIE_ASPM_ON_SAVE = "powersupersave";

            RUNTIME_PM_ON_AC = "on";
            RUNTIME_PM_ON_BAT = "auto";
            RUNTIME_PM_ON_SAVE = "auto";
            RUNTIME_PM_DRIVER_DENYLIST = "amdgpu mei_me nouveau nvidia xhci_hcd";

            # --- Wi-Fi (Intel AX200) & Audio ---
            WIFI_PWR_ON_AC = "off";
            WIFI_PWR_ON_BAT = "on";
            WOL_DISABLE = "Y";

            SOUND_POWER_SAVE_ON_AC = 1;
            SOUND_POWER_SAVE_ON_BAT = 1;
            SOUND_POWER_SAVE_CONTROLLER = "Y";

            # --- USB (1044:7a3f keyboard excluded below via udev) ---
            USB_AUTOSUSPEND = 1;
            USB_DENYLIST = "1044:7a3f";
            USB_EXCLUDE_AUDIO = 1;
            USB_EXCLUDE_BTUSB = 0;
            USB_EXCLUDE_PHONE = 0;
            USB_EXCLUDE_PRINTER = 1;
            USB_EXCLUDE_WWAN = 0;
          };
        };

        udev.extraRules = ''
          ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="1044", ATTR{idProduct}=="7a3f", ATTR{power/control}="on"
        '';

        # Dbus Service providing historical battery stats, access to external device batteries... etc.
        upower.enable = true;
      };

      systemd.sleep.settings.Sleep = {
        HibernateDelaySec = "1h";
      };

      environment.persistence."/persist" = lib.mkIf config.dendrix.hasImpermanence {
        directories = [
          "/var/lib/upower"
          "/var/lib/tlp"
        ];
      };
    };
}
