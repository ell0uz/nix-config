{ config, ... }:
let
  flakeConfig = config;
  c = flakeConfig.dendrix.colors;
in
{
  flake.wrappers.noctalia =
    { wlib, ... }:
    {
      imports = [ wlib.wrapperModules.noctalia ];

      # Custom M3 palette → $NOCTALIA_CONFIG_HOME/noctalia/custom.json
      # Activated via theme.custom_palette = "custom" below.
      colors = {
        mPrimary = "#${c.base0D}";
        mOnPrimary = "#${c.base00}";
        mSecondary = "#${c.base0E}";
        mOnSecondary = "#${c.base00}";
        mTertiary = "#${c.base0C}";
        mOnTertiary = "#${c.base00}";
        mError = "#${c.base08}";
        mOnError = "#${c.base00}";
        mSurface = "#${c.base00}";
        mOnSurface = "#${c.base05}";
        mSurfaceVariant = "#${c.base01}";
        mOnSurfaceVariant = "#${c.base03}";
        mOutline = "#${c.base03}";
        mShadow = "#000000";
      };

      settings = {
        theme = {
          # Start dark; manual toggle via IPC, no schedule.
          mode = "dark";
          # Shell follows the mode (default, listed for clarity).
          shell_mode = "follow";
          # CRITICAL: point at colors.json above. Without this, `colors` is dead.
          custom_palette = "custom";
        };

        # ↓ paste your dumped / handwritten settings here ↓
        # bar = { position = "top"; … };
        # general = { … };
      };
    };

  flake.modules.nixos.noctalia = { lib, ... }: {
    networking.networkmanager.enable = lib.mkDefault true;
    hardware.bluetooth.enable = lib.mkDefault true;
    services.power-profiles-daemon.enable = lib.mkDefault true;
    services.upower.enable = lib.mkDefault true;
  };

  flake.modules.homeManager.noctalia =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      imports = [ flakeConfig.flake.wrappers.noctalia.install ];

      wrappers.noctalia.enable = true;

      # Config lives in store → nothing to persist for config.
      # State + cache are under $HOME → persist across reboots.
      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".cache/noctalia"
        ];
      };
    };
}
