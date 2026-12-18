{ inputs, ... }:
{
  flake.modules.nixos.impermanence =
    {
      config,
      lib,
      pkgs,
      utils,
      ...
    }:
    {
      # Always import the NixOS module so Home Manager persistence options exist
      imports = [ inputs.impermanence.nixosModules.impermanence ];

      config = lib.mkIf config.dendrix.hasImpermanence {
        # Ensure /persist and /var/log are mounted in Stage 1 before activation
        fileSystems."/persist".neededForBoot = true;
        fileSystems."/var/log".neededForBoot = true;

        # Use systemd in initrd for deterministic LUKS unlock -> hibernate check -> rollback ordering
        boot.initrd.systemd = {
          services.rollback = {
            description = "Rollback Btrfs @root subvolume to pristine @root-blank";
            wantedBy = [ "initrd.target" ];
            requires = [ "${utils.escapeSystemdPath "/dev/mapper/nixos"}.device" ];
            after = [
              "${utils.escapeSystemdPath "/dev/mapper/nixos"}.device"
              "systemd-cryptsetup@nixos.service"
              # Allow hibernation to resume before trying to alter any data
              "local-fs-pre.target"
            ];
            before = [ "sysroot.mount" ];
            unitConfig.DefaultDependencies = false;
            serviceConfig.Type = "oneshot";
            path = with pkgs; [
              btrfs-progs
              coreutils
              findutils
              util-linux
            ];
            script = ''
              mkdir -p /btrfs_tmp
              mount -t btrfs -o subvolid=5 /dev/mapper/nixos /btrfs_tmp
              trap 'umount /btrfs_tmp || true' EXIT

              if [[ -e /btrfs_tmp/@root && -e /btrfs_tmp/@root-blank ]]; then
                mkdir -p /btrfs_tmp/@old_roots
                timestamp=$(date --date="@$(stat -c %Y /btrfs_tmp/@root)" "+%Y-%m-%d_%H:%M:%S")
                archive="/btrfs_tmp/@old_roots/$timestamp"
                suffix=1
                while [[ -e "$archive" ]]; do
                  archive="/btrfs_tmp/@old_roots/$timestamp-$suffix"
                  suffix=$((suffix + 1))
                done
                mv /btrfs_tmp/@root "$archive"
              fi

              if [[ -d /btrfs_tmp/@old_roots ]]; then
                keep_newest=5
                mapfile -d "" -t all_roots < <(find /btrfs_tmp/@old_roots -mindepth 1 -maxdepth 1 -print0 | sort -rz)
                total_roots=''${#all_roots[@]}
                if ((total_roots > keep_newest)); then
                  for ((i = keep_newest; i < total_roots; i++)); do
                    old_root="''${all_roots[$i]}"
                    if [[ -n "$(find "$old_root" -maxdepth 0 -mtime +30 -print)" ]]; then
                      btrfs subvolume delete --recursive "$old_root"
                    fi
                  done
                fi
              fi

              if [[ ! -e /btrfs_tmp/@root ]]; then
                btrfs subvolume snapshot /btrfs_tmp/@root-blank /btrfs_tmp/@root
              fi
            '';
          };
        };

        # Core OS system paths (feature-specific paths live inside their feature modules)
        environment.persistence."/persist" = {
          hideMounts = true;
          directories = [
            "/var/lib/nixos"
            "/var/lib/systemd/coredump"
            "/var/lib/systemd/timers"
          ];
          files = [
            "/etc/machine-id"
          ];
        };
      };
    };

  flake.modules.homeManager.impermanence =
    { osConfig, lib, ... }:
    lib.mkIf osConfig.dendrix.hasImpermanence {
      # Core user baseline paths (maps into /persist/home/<user>/)
      home.persistence."/persist" = {
        directories = [
          "Documents"
          "Downloads"
          "Pictures"
          "Desktop"
          "Music"
          "Projects"
          "Public"
          "Templates"
          "Videos"
          {
            directory = ".ssh";
            mode = "0700";
          }
          {
            directory = ".gnupg";
            mode = "0700";
          }
          {
            directory = ".local/share/keyrings";
            mode = "0700";
          }
        ];
      };
    };
}
