# Architecture

This page describes the configuration that is present in this repository. It is a map of the current implementation, not a promise that every shared feature is appropriate for every machine.

## Flake entry point and module discovery

[`flake.nix`](../flake.nix) loads pinned inputs from [`.tack/pins.toml`](../.tack/pins.toml) and [`.tack/pins.lock.json`](../.tack/pins.lock.json) via `import ./.tack` (with `overrides = args.tackOverrides or { }`). Its outputs call `flake-parts.lib.mkFlake`, passing `inputs.import-tree ./modules` as the flake-parts module tree.
[`modules/flake/modules.nix`](../modules/flake/modules.nix) imports flake-parts' `modules` flake module, which supplies the `flake.modules` module classes used by the feature files. Import-tree discovers ordinary module files below `modules/`; paths whose names start with `_` are excluded. As a result:

- `modules/features/` contains auto-discovered shared feature definitions (`apps`, `cli`, `core`, `desktop`, `dev`, `hardware`, `security`, `services`, `shell`, `theme`).
- `modules/flake/` contains flake-parts wiring: [`hosts.nix`](../modules/flake/hosts.nix) defines NixOS host outputs, [`disko.nix`](../modules/flake/disko.nix) defines Disko outputs, [`identity.nix`](../modules/flake/identity.nix) holds user/Cachix identity, [`system.nix`](../modules/flake/system.nix) lists systems (`x86_64-linux`, `aarch64-linux`), [`theme.nix`](../modules/flake/theme.nix) exposes Base24 options/tokens, and [`wrappers.nix`](../modules/flake/wrappers.nix) configures `nix-wrapper-modules`.
- `modules/packages/` contains local packages and Rust TUIs (`nick`, `aorus-fan`, `aorus-mux`, `aorus-laptop`, `opengigabyte`).
- `modules/_hosts/` and `modules/_lib/` are implementation details, not auto-imported feature modules. Hosts and helper functions are referenced explicitly.
- `modules/_example/` is an example, not an enabled feature.

## Module classes and composition

Feature files export named modules under `flake.modules.nixos` and/or `flake.modules.homeManager`. For example, [`modules/features/core/users.nix`](../modules/features/core/users.nix) exports a NixOS module, while [`modules/features/cli/nh.nix`](../modules/features/cli/nh.nix) configures Home Manager. A feature can export both classes if it needs both operating-system and user-level settings.
[`modules/_lib/mkhost.nix`](../modules/_lib/mkhost.nix) collects every discovered NixOS module and adds them to each generated NixOS configuration. It also collects every discovered Home Manager module and passes those as Home Manager `sharedModules`. This means a feature is generally offered to both hosts; its NixOS or Home Manager options, or an explicit `lib.mkIf` guard, determine whether it has an effect. The module's name does not select a host.
The host builder also combines shared NixOS modules (including Home Manager, sops-nix, NUR, and nix-index-database), the host module, `dendrix` options, the Rust overlay, and per-host Home Manager identity/state-version settings. `dendrix` options are declared in [`modules/_lib/dendrix-options.nix`](../modules/_lib/dendrix-options.nix). Features use these typed flags to gate hardware, WSL, and impermanence settings; for example, [`modules/features/hardware/graphics/nvidia.nix`](../modules/features/hardware/graphics/nvidia.nix) checks `dendrix.hasNvidia`.

## Host construction

[`modules/flake/hosts.nix`](../modules/flake/hosts.nix) is the authoritative list of current NixOS outputs. It invokes `mkHost` with one explicit host directory, host options, and any extra modules:

| Output | Host settings | Host-specific construction |
| --- | --- | --- |
| `nixosConfigurations.umbreon` | `ell`, `x86_64-linux`, Intel + NVIDIA, impermanence + `keyring.inheritLuksKey` enabled | [`modules/_hosts/umbreon/default.nix`](../modules/_hosts/umbreon/default.nix) imports hardware details and `nixosModules.disko-umbreon`; `modules/flake/hosts.nix` adds `inputs.flea.nixosModules.airdrop`. |
| `nixosConfigurations.winpooter` | `ell`, `x86_64-linux`, WSL enabled, impermanence disabled | [`modules/_hosts/winpooter/default.nix`](../modules/_hosts/winpooter/default.nix) enables WSL and sets its default user; `modules/flake/hosts.nix` adds `inputs.nixos-wsl.nixosModules.default`. |
Both host files set their platform, hostname, and NixOS state version from `dendrix`. The state versions are migration compatibility settings, not a declaration of the current NixOS release; change them only as an intentional migration.

## Feature selection examples

- Common user and Nix settings are exported in [`modules/features/core/users.nix`](../modules/features/core/users.nix) and [`modules/features/core/nix-settings.nix`](../modules/features/core/nix-settings.nix).
- Desktop, bootloader, and physical-device features commonly skip WSL using `dendrix.isWSL`; see [`modules/features/desktop/sddm.nix`](../modules/features/desktop/sddm.nix) and [`modules/features/core/boot.nix`](../modules/features/core/boot.nix).
- Intel and NVIDIA configuration is conditional on host flags; Umbreon sets both flags in `modules/flake/hosts.nix`.
- [`modules/features/core/impermanence.nix`](../modules/features/core/impermanence.nix) imports the Impermanence module for Home Manager options, but activates the root rollback and persistence configuration only when `dendrix.hasImpermanence` is true. That flag is currently true only for Umbreon.
- [`modules/flake/disko.nix`](../modules/flake/disko.nix) currently exports `diskoConfigurations.umbreon` and `nixosModules.disko-umbreon`. Winpooter has no Disko layout in this repository.
For examples of adding a module without changing this composition model, see [Adding a feature](module-example.md).
- [`modules/features/security/keyring.nix`](../modules/features/security/keyring.nix) configures `oo7` (`services.oo7.enable`), `oo7-pam`, `services.gnome.gcr-ssh-agent.enable`, and conditional SDDM autologin LUKS key inheritance while skipping WSL via `dendrix.isWSL`, persisting `~/.local/share/keyrings` (`mode = "0700"`) under `/persist`.
- [`modules/features/apps/gaming.nix`](../modules/features/apps/gaming.nix) and [`modules/features/hardware/gamemode.nix`](../modules/features/hardware/gamemode.nix) configure the non-WSL gaming stack (Steam with `gamescopeSession`, `protontricks`, `proton-ge-bin`, general controller support via `uinput`, `xpadneo`, and `game-devices-udev-rules`, `gamescope`, `protonup-qt`, `lutris`, `heroic`, GameMode with `enableRenice = true`, `mangohud`, `goverlay`, and `vkbasalt`), persisting game data and writable overlay configs under `/persist`.
- [`modules/flake/theme.nix`](../modules/flake/theme.nix), [`modules/features/theme/colors.nix`](../modules/features/theme/colors.nix), and [`modules/features/theme/specialisations.nix`](../modules/features/theme/specialisations.nix) implement system-wide Base24 theming (`gruvbox-dark.yaml` for dark, `catppuccin-latte.yaml` for light, defaulting to dark) with NixOS/Home Manager propagation and both `dark` and `light` specialisations; both layers share `resolveWithPolarity` from [`modules/_lib/dendrix-base24.nix`](../modules/_lib/dendrix-base24.nix), custom apps and wrappers read `config.dendrix.*` / `osConfig.dendrix.*` directly, and `nick` discovers those specialisations for its picker.
- [`modules/features/theme/opacity.nix`](../modules/features/theme/opacity.nix) and [`modules/features/theme/radius.nix`](../modules/features/theme/radius.nix) supply shared `dendrix.opacity` and `dendrix.radius` defaults; terminals read the former, while Umbriel, Noctalia, and `wlr-which-key` read the latter so window, window corner curve (`smooth` squircle vs `circular`), shell, bar, capsule, dock, and overlay radii can be tuned from one place.
- [`modules/features/apps/opencode.nix`](../modules/features/apps/opencode.nix) generates an OpenCode 2 V2 theme from the dark and light Base24 schemes via [`modules/_lib/dendrix-opencode-theme.nix`](../modules/_lib/dendrix-opencode-theme.nix), installs it as `~/.config/opencode/themes/dendrix.json`, and selects it through `OPENCODE_CLI_CONFIG_CONTENT` with `mode = "system"` so it follows the terminal's appearance without replacing the user's `~/.config/opencode` directory.
