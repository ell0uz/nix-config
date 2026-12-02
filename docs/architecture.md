# Architecture & Module System

This repository uses the **dendritic pattern** powered by
[`flake-parts`](https://flake.parts/) and
[`import-tree`](https://github.com/denful/import-tree).

## Entry Point (`flake.nix`)

`flake.nix` delegates output generation directly to `flake-parts`:

```nix
outputs =
  inputs:
  inputs.flake-parts.lib.mkFlake { inherit inputs; } (
    inputs.import-tree ./modules
  );
```

- `import-tree` recursively imports every `.nix` file under `modules/`
  **except** paths containing a component prefixed with `_` (such as
  `modules/_lib/`, `modules/_hosts/`, `modules/_example/`, and
  `modules/overlays/*/_package.nix`).
- `modules/modules.nix` loads `inputs.flake-parts.flakeModules.modules`,
  enabling `flake.modules.nixos.<name>` and `flake.modules.homeManager.<name>`.
- A single feature file under `modules/features/` can declare both NixOS and
  Home Manager configuration for an aspect in one place (for example,
  `modules/features/desktop/plasma6.nix` and `modules/features/core/shell.nix`).

## Host Assembly (`mkHost` & `dendrix`)

Hosts are defined in `modules/hosts.nix` using `modules/_lib/mkhost.nix`:

1. **Auto-included base modules**:
   - `modules/_lib/dendrix-options.nix` (defines `options.dendrix.*`)
   - `determinate.nixosModules.default`
   - `nixpkgs.nixosModules.notDetected`
   - `home-manager.nixosModules.home-manager`
   - `nur.modules.nixos.default`
   - `agenix.nixosModules.default`
   - `nix-index-database.nixosModules.default`
2. **Auto-included aspects**:
   - All `builtins.attrValues config.flake.modules.nixos` are added to
     `nixosSystem.modules`.
   - All `builtins.attrValues config.flake.modules.homeManager` are added to
     `home-manager.sharedModules` (with `useGlobalPkgs = true`,
     `useUserPackages = true`, and `backupFileExtension = "hm-backup"`).
3. **Host-specific module & flags**:
   - The host's `hostModule` (`modules/_hosts/<host>`) and any `extraModules`
     (such as `inputs.nixos-wsl.nixosModules.default` for `winpooter`).
   - `rust-overlay.overlays.default` is applied globally via `nixpkgs.overlays`.

### `dendrix` Options

Defined in `modules/_lib/dendrix-options.nix`, these flags control conditional
behavior across aspects:

| Option | Type | Default | Purpose |
| --- | --- | --- | --- |
| `hostname` | `str` | — | Hostname (`networking.hostName` and host checks) |
| `userName` | `str` | `"nixos"` | Primary user and Home Manager target user |
| `hasIntel` | `bool` | `false` | Enables Intel VA-API/QSV graphics and Intel microcode |
| `hasNvidia` | `bool` | `false` | Enables open NVIDIA production drivers and CUDA support |
| `isWSL` | `bool` | `false` | Disables bare-metal hardware, boot, display, and desktop modules; enables WSL `sudo-rs` `NOPASSWD` rule |
| `hasImpermanence` | `bool` | `false` | Enables initrd `@root` rollback and `/persist` bind-mounts (also gated on `!isWSL`) |
| `system` | `"x86_64-linux"` \| `"aarch64-linux"` | — | Target platform (`nixpkgs.hostPlatform`) |
| `stateVersion` | `str` | — | `system.stateVersion` |
| `homeStateVersion` | `str` | — | `home.stateVersion` |

## Feature Catalog (`modules/features/`)

### Core (`modules/features/core/`)

| File | Aspect(s) | Summary |
| --- | --- | --- |
| `boot.nix` | `nixos.boot` | Limine EFI bootloader (`maxGenerations = 10`, `enrollConfig = true`), Plymouth (`simpledrm`), `sbctl`, Intel microcode (`!isWSL`) |
| `cachix.nix` | `nixos.cachix`, `homeManager.cachix` | Installs `cachix` and persists `~/.config/cachix` |
| `command-not-found.nix` | `homeManager.command-not-found` | Enables `nix-index` via `nix-index-database` |
| `impermanence.nix` | `nixos.impermanence`, `homeManager.impermanence` | Always imports `impermanence` module; when `hasImpermanence && !isWSL`, runs systemd initrd `@root` rollback (30-day `@old_roots` retention) and persists baseline OS/home paths |
| `kernel.nix` | `nixos.kernel` | Sets `boot.kernelPackages = pkgs.linuxPackages_latest` (`!isWSL`) |
| `locale.nix` | `nixos.locale` | Sets `en_US.UTF-8` and `services.tzupdate` (timer disabled) |
| `networking.nix` | `nixos.networking` | Enables NetworkManager, adds user to `networkmanager`, persists connections (`!isWSL`) |
| `nix-ld.nix` | `nixos.nix-ld` | Enables `programs.nix-ld` for dynamically linked binaries |
| `nix-settings.nix` | `nixos.nix-settings` | Shared substituters, trusted keys, flakes, `eval-cores = 0`, `max-jobs = "auto"`, `allowUnfree`, `!include` GitHub access token, disables Determinate telemetry |
| `performance.nix` | `nixos.performance` | Keeps `man` pages enabled while disabling `documentation.man.cache` for faster builds |
| `secrets.nix` | `nixos.secrets` | Configures `agenix` `user-password` and `nix-access-token` secrets + installs `agenix` CLI |
| `shell.nix` | `nixos.shell`, `homeManager.shell` | Fish shell + Starship (`catppuccin-powerline` preset, transient prompt) |
| `systemd.nix` | `nixos.systemd` | Enables `systemd.enableStrictShellChecks` |
| `users.nix` | `nixos.users` | Sets `mutableUsers = false`, creates `root` and `dendrix.userName` (`wheel`, `fish`, `agenix` password) |
| `utilities.nix` | `nixos.utilities`, `homeManager.utilities` | Enables `comma`, installs `curl`, `wget`, and `just` |

### Apps, Desktop, Dev, Hardware, Security

- **Apps (`modules/features/apps/`)**: `brave-origin` (`!isWSL`), `btop`, `nh`
  (`flake = "/home/<user>/nix-config"`), `witr`.
- **Desktop (`modules/features/desktop/`)**: `ly` display manager, `plasma6`
  (with `plasma-login-manager` disabled by default), `umbriel` compositor
  (autostarting `noctalia`), and `noctalia` shell (dark theme, all gated on
  `!isWSL`).
- **Dev (`modules/features/dev/`)**: `devenv`, `direnv` (with `nix-direnv`,
  silent mode, and `.local/share/direnv` persistence), `gh`, `git` (`ell0uz` /
  `ell@ell0.uz`, LFS, `main`), `jujutsu`, `jjui`, `vscodium` (`!isWSL`).
- **Hardware (`modules/features/hardware/`)**:
  - `audio.nix`: PipeWire (ALSA 32-bit, Pulse, WirePlumber, `pw-jack`) + `rtkit`
    (`!isWSL`).
  - `bluetooth.nix`: Bluetooth (`powerOnBoot = false`) + `bluetuith` (`!isWSL`).
  - `firmware.nix`: `services.fwupd` (`!isWSL`).
  - `aorus-modules.nix`: Adds `aorus-laptop` and `opengigabyte`
    overlays/modules/udev rules when `hostname == "umbreon"`, blacklists
    `asus_wmi`.
  - `power.nix`: `thermald`, `upower`, `suspend-then-hibernate` on lid switch
    (`HibernateDelaySec = "1h"`), `auto-cpufreq` disabled (`!isWSL`).
  - `graphics/intel.nix`: `modesetting`, `intel-media-driver` (`iHD`),
    `vpl-gpu-rt`, `i915.enable_guc=3` (`hasIntel`).
  - `graphics/nvidia.nix`: Open NVIDIA `production` branch driver, finegrained
    power management, `cudaSupport = true` (`hasNvidia`).
- **Security (`modules/features/security/`)**: `sudo-rs.nix` disables standard
  `sudo`, enables `sudo-rs`, and grants `wheel` `NOPASSWD` under `isWSL`.

## Overlays & Custom Packages (`modules/overlays/`)

- `aorus-laptop`: Out-of-tree `tangalbert919/gigabyte-laptop-wmi` driver for
  Gigabyte Aero/AORUS EC fan and charge control.
- `opengigabyte`: Out-of-tree `blmhemu/opengigabyte` HID/keyboard kernel driver
  and patched udev rules.

Both expose `flake.overlays.<name>` (via `kernelPackagesExtensions` so they
follow the active host kernel) and `packages.<system>.<name>`.

## Formatting, Linting & CI

- **Formatter (`modules/formatter.nix`)**: `treefmt-nix` configures `nixfmt-rs`,
  `statix` (configured via `statix.toml`), `deadnix`, `rumdl-check`,
  `rumdl-format`, `yamlfmt`, `shfmt`, and `typos`.
- **CI (`.github/workflows/ci.yaml`)**:
  1. `check-and-format`: Builds and pushes the formatter, runs
     `nix fmt -- --ci .` and `nix flake check`.
  2. `eval`: Evaluates `.#hydraJobs` (`devshell`, `winpooter`, `umbreon`) using
     `Mic92/hestia/matrix@v3`.
  3. `build`: Builds each job and pushes closures to
     `ell-nixos-config.cachix.org`.
- **Automation**: `.github/workflows/update-flake-lock.yaml` opens weekly flake
  lock PRs; `.github/workflows/gc.yaml` runs daily Hestia cache GC.
