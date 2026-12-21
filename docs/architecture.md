# Architecture

This page describes the configuration that is present in this repository. It is a map of the current implementation, not a promise that every shared feature is appropriate for every machine.

## Flake entry point and module discovery

[`flake.nix`](../flake.nix) declares the NixOS, flake-parts, import-tree, Home Manager, sops-nix, impermanence, Disko, and host-specific inputs. Its outputs call `flake-parts.lib.mkFlake`, passing `inputs.import-tree ./modules` as the flake-parts module tree.
[`modules/modules.nix`](../modules/modules.nix) imports flake-parts' `modules` flake module, which supplies the `flake.modules` module classes used by the feature files. Import-tree discovers ordinary module files below `modules/`; paths whose names start with `_` are excluded. As a result:

- `modules/features/` contains auto-discovered shared feature definitions.
- `modules/hosts.nix` defines the NixOS host outputs.
- `modules/disko.nix` defines Disko outputs for the bare-metal host.
- `modules/_hosts/` and `modules/_lib/` are implementation details, not auto-imported feature modules. Hosts and helper functions are referenced explicitly.
- `modules/_example/` is an example, not an enabled feature.
[`modules/system.nix`](../modules/system.nix) lists the systems used by per-system flake outputs. The two NixOS hosts currently target `x86_64-linux`.

## Module classes and composition

Feature files export named modules under `flake.modules.nixos` and/or `flake.modules.homeManager`. For example, [`modules/features/core/users.nix`](../modules/features/core/users.nix) exports a NixOS module, while [`modules/features/apps/nh.nix`](../modules/features/apps/nh.nix) configures Home Manager. A feature can export both classes if it needs both operating-system and user-level settings.
[`modules/_lib/mkhost.nix`](../modules/_lib/mkhost.nix) collects every discovered NixOS module and adds them to each generated NixOS configuration. It also collects every discovered Home Manager module and passes those as Home Manager `sharedModules`. This means a feature is generally offered to both hosts; its NixOS or Home Manager options, or an explicit `lib.mkIf` guard, determine whether it has an effect. The module's name does not select a host.
The host builder also combines shared NixOS modules (including Home Manager, sops-nix, NUR, and nix-index-database), the host module, `dendrix` options, the Rust overlay, and per-host Home Manager identity/state-version settings. `dendrix` options are declared in [`modules/_lib/dendrix-options.nix`](../modules/_lib/dendrix-options.nix). Features use these typed flags to gate hardware, WSL, and impermanence settings; for example, [`modules/features/hardware/graphics/nvidia.nix`](../modules/features/hardware/graphics/nvidia.nix) checks `dendrix.hasNvidia`.

## Host construction

[`modules/hosts.nix`](../modules/hosts.nix) is the authoritative list of current NixOS outputs. It invokes `mkHost` with one explicit host directory, host options, and any extra modules:

| Output | Host settings | Host-specific construction |
| --- | --- | --- |
| `nixosConfigurations.umbreon` | `ell`, `x86_64-linux`, Intel + NVIDIA, impermanence enabled | [`modules/_hosts/umbreon/default.nix`](../modules/_hosts/umbreon/default.nix) imports hardware details and `nixosModules.disko-umbreon`; the `nixos-wsl` module is not included. |
| `nixosConfigurations.winpooter` | `ell`, `x86_64-linux`, WSL enabled, impermanence disabled | [`modules/_hosts/winpooter/default.nix`](../modules/_hosts/winpooter/default.nix) enables WSL and sets its default user; `modules/hosts.nix` adds `inputs.nixos-wsl.nixosModules.default`. |
Both host files set their platform, hostname, and NixOS state version from `dendrix`. The state versions are migration compatibility settings, not a declaration of the current NixOS release; change them only as an intentional migration.

## Feature selection examples

- Common user and Nix settings are exported in [`modules/features/core/users.nix`](../modules/features/core/users.nix) and [`modules/features/core/nix-settings.nix`](../modules/features/core/nix-settings.nix).
- Desktop, bootloader, and physical-device features commonly skip WSL using `dendrix.isWSL`; see [`modules/features/desktop/sddm.nix`](../modules/features/desktop/sddm.nix) and [`modules/features/core/boot.nix`](../modules/features/core/boot.nix).
- Intel and NVIDIA configuration is conditional on host flags; Umbreon sets both flags in `modules/hosts.nix`.
- [`modules/features/core/impermanence.nix`](../modules/features/core/impermanence.nix) imports the Impermanence module for Home Manager options, but activates the root rollback and persistence configuration only when `dendrix.hasImpermanence` is true. That flag is currently true only for Umbreon.
- [`modules/disko.nix`](../modules/disko.nix) currently exports `diskoConfigurations.umbreon` and `nixosModules.disko-umbreon`. Winpooter has no Disko layout in this repository.
For examples of adding a module without changing this composition model, see [Adding a feature](module-example.md).
- [`modules/features/desktop/keyring.nix`](../modules/features/desktop/keyring.nix) configures KWallet (`kwallet`, `kwallet-pam`, `kwalletmanager`), PAM wallet unlocking, and conditional SDDM autologin LUKS key inheritance while skipping WSL via `dendrix.isWSL`, persisting `~/.local/share/kwalletd` and `~/.config/kwalletrc` (`mode = "0700"`) under `/persist`.
