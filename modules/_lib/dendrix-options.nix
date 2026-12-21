{ lib, ... }: {
  options.dendrix = {
    hostname = lib.mkOption {
      type = lib.types.str;
      description = "Hostname of this machine";
    };

    userName = lib.mkOption {
      type = lib.types.str;
      description = "User name for the primary user";
      default = "nixos";
    };

    hasIntel = lib.mkOption {
      type = lib.types.bool;
      description = "Whether this machine has an Intel GPU";
      default = false;
    };

    hasNvidia = lib.mkOption {
      type = lib.types.bool;
      description = "Whether this machine has an NVIDIA GPU";
      default = false;
    };

    isWSL = lib.mkOption {
      type = lib.types.bool;
      description = "Whether this machine is running under WSL";
      default = false;
    };

    hasImpermanence = lib.mkOption {
      type = lib.types.bool;
      description = "Whether this machine has Impermanence";
      default = false;
    };

    keyring.inheritLuksKey = lib.mkEnableOption
      "passing an available systemd-initrd LUKS key to PAM";

    system = lib.mkOption {
      type = lib.types.enum [
        "x86_64-linux"
        "aarch64-linux"
      ];
      description = "System architecture for this host";
    };

    stateVersion = lib.mkOption {
      type = lib.types.str;
      description = "NixOS state version for this host";
    };

    homeStateVersion = lib.mkOption {
      type = lib.types.str;
      description = "Home Manager state version for this host";
    };
  };
}
