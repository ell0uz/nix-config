<!-- markdownlint-disable MD033 MD041 -->

<h2 align="center">:snowflake: ell's nix config :snowflake:</h2>

<p align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/palette/macchiato.png" width="400" />
</p>

<p align="center">
  <a href="https://nixos.org/">
    <img src="https://img.shields.io/badge/NixOS-unstable-informational.svg?style=for-the-badge&logo=nixos&color=F2CDCD&logoColor=D9E0EE&labelColor=302D41">
  </a>
  <a href="https://flake.parts">
    <img src="https://img.shields.io/badge/Flake-Parts-informational.svg?style=for-the-badge&logo=nixos&color=74c7ec&logoColor=D9E0EE&labelColor=302D41">
  </a>
</p>

<!-- markdownlint-enable MD033 MD041 -->

A personal NixOS and Home Manager flake built with flake-parts. Its current NixOS outputs target two `x86_64-linux` systems:

| Output | Platform and assumptions |
| --- | --- |
| `nixosConfigurations.umbreon` | Bare-metal AORUS laptop for user `ell`, with Intel and NVIDIA graphics, Windows boot integration, and impermanence. Its LUKS/Btrfs layout, target NVMe device, EFI entry, and hibernation settings are specific to the configured machine. |
| `nixosConfigurations.winpooter` | NixOS under WSL for user `ell`. It assumes an already-installed WSL environment and has no Disko layout or impermanence configuration. |

This is a personal configuration, not a ready-to-install template. Shared features in [`modules/features/`](modules/features/) are composed into both hosts, with some gated by host options. The supported targets are the configured AORUS laptop hardware and an already-provisioned NixOS WSL environment, not arbitrary machines. Review the host-specific setup and recovery guides, verify hardware identifiers, and arrange private-input and age-identity access before using either configuration.

## Start here

1. Read [Architecture](docs/architecture.md) to understand module discovery and host composition.
2. Review [Operations](docs/operations.md) before evaluating or applying a configuration; it distinguishes evaluation and building from activation.
3. From the repository root, `just test` evaluates the flake's evaluation tests. `just eval-host umbreon` or `just eval-host winpooter` evaluates a host without activating it. Fetching the private `ell0uz/nix-secrets` input may require read-only SSH access; age decryption separately requires an authorized private identity. See [Secret handling](docs/secrets.md). Do not use Umbreon's provisioning configuration on another machine.

## Repository map

- [`flake.nix`](flake.nix) declares inputs and loads the module tree.
- [`modules/hosts.nix`](modules/hosts.nix) defines the current NixOS outputs; [`modules/_hosts/`](modules/_hosts/) contains host-specific settings.
- [`modules/features/`](modules/features/) contains shared features organized by apps, core, desktop, dev, hardware, security, and services.
- [`modules/_example/module.nix`](modules/_example/module.nix) is a reusable module example. The `_example` directory is excluded from automatic discovery; see [Adding a feature](docs/module-example.md) to adapt it.

Umbreon's storage, persistence, graphics, and boot settings are hardware-dependent. Winpooter assumes WSL is already provisioned; this repository does not provide a WSL provisioning flow. Initial age-identity placement, physical installation, and recovery have not been tested here. Evaluation alone does not verify installation or hardware behavior. See the dedicated guides rather than treating either host as a general-purpose installation recipe.

## Guides

- [Architecture](docs/architecture.md) — flake-parts layout, module classes, host construction, and feature composition.
- [Operations](docs/operations.md) — evaluation, rebuilds, host-specific operations, persistence, and recovery.
- [Disk provisioning](docs/disko.md) — Umbreon's machine-specific Disko layout and destructive provisioning procedure.
- [Secret handling](docs/secrets.md) — private input access, age encryption, and secret maintenance.
- [Adding a feature](docs/module-example.md) — examples for extending shared modules.
