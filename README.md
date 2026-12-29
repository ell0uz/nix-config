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
2. Choose the intended host below and review its setup assumptions before evaluating or applying a configuration.
3. Review [Operations](docs/operations.md) for the safe evaluation/build/activation workflow and recovery boundaries.
4. From the repository root, `just test` evaluates the flake's evaluation tests. `just eval-host umbreon` or `just eval-host winpooter` evaluates a host without activating it. Evaluation may require SSH read access to the private `ell0uz/nix-secrets` input; see [Secret handling](docs/secrets.md). Access to that input is not the same as having an age identity that can decrypt secret values with sops-nix.
5. For the interactive console, run `nix develop` and then `just nick` (or use the `nick-*` recipes shown by `just --list`). The Rust `nick` package is also runnable directly with `nix run .#nick -- --help`.

The toolkit can list configured hosts and NixOS specialisations (`default`, `dark`, `light`, plus live built entries), evaluate or build either output, switch hosts or specialisations with confirmation, run existing checks/maintenance recipes, launch `aorus-fan`/`aorus-mux`, and open the checked-in install/recovery guides. `umbreon` is the hardware-specific host; `winpooter` is an already-provisioned WSL distribution. Disko provisioning, initial installation, secrets, garbage collection, generation cleanup, and pin updates remain explicit manual operations; the helper will not run install/storage/secret commands and requires confirmation before activation or mutating maintenance tasks. See [Toolkit usage and limits](docs/operations.md#interactive-toolkit) for prerequisites, examples, and no-terminal behavior.

## Host-specific setup

| Host | Start here | Important boundary |
| --- | --- | --- |
| Umbreon | [Umbreon-only provisioning](docs/operations.md#umbreon-only-provisioning) and [Bare-metal installation](docs/install.md) | Bare-metal, hardware-specific setup. Disko is destructive and must not be run outside an explicitly backed-up live-ISO preflight. |
| Winpooter | [Winpooter-only WSL operations](docs/operations.md#winpooter-only-wsl-operations) | NixOS distribution setup inside an existing WSL installation. This repository does not provide Windows-side installation or distribution-management steps. |

## Contributor workflow

Start with [Adding a feature](docs/module-example.md), then use [Architecture](docs/architecture.md) to check where a module belongs. Feature changes should normally:

1. Place reusable behavior under `modules/features/<category>/`.
2. Keep machine-specific settings in `modules/_hosts/<host>/`.
3. Format with `nix fmt`.
4. Run `just test`.
5. Evaluate each affected host with `just eval-host umbreon` and/or `just eval-host winpooter`.

Evaluation catches Nix errors but does not validate hardware, WSL lifecycle behavior, service behavior, or secret decryption.

## Recovery

Umbreon persistence and recovery prerequisites are documented in [Umbreon persistence and recovery](docs/operations.md#umbreon-persistence-and-recovery). Its root rollback is ephemeral by design: unconfigured files under `/` or the user's home may be lost, and the LUKS passphrase is required to recover persistent encrypted data. Do not use Disko as a recovery attempt.

For activation failures on any host, inspect `just history`, then use `sudo nixos-rebuild switch --rollback` only after verifying that the target machine and previous generation are available. See [Troubleshooting](docs/operations.md#troubleshooting) for host-specific checks.

## Validation status

The repository configuration and documentation have been checked against the current flake outputs and source paths. CI can check formatting and evaluation with placeholder private-input data, but that does not prove access to the real vault or successful secret decryption. Umbreon installation/provisioning, EFI and hibernation behavior, WSL lifecycle behavior, and host activation/recovery remain unverified unless independently tested on the target host.

## Forking

Personal values (primary user name, Git/Jujutsu author, personal Cachix cache) live in [`modules/flake/identity.nix`](modules/flake/identity.nix). Set `identity.cachix = null` to drop the personal cache. The `ell-nixos-config` entries in `nixConfig` in `flake.nix` must be edited by hand because `nixConfig` cannot reference modules. The hosts in [`modules/flake/hosts.nix`](modules/flake/hosts.nix) and [`modules/_hosts/`](modules/_hosts/) are hardware-specific; replace them with your own. Point the `mysecrets` input at your own vault (see [Secret handling](docs/secrets.md)).

CI enables each feature only when its credentials are configured, so a fork with no configuration still passes flake checks and evaluation:

| Configuration | Enables |
| --- | --- |
| `SSH_PRIVATE_KEY` secret | Fetching the real `mysecrets` vault and building host closures on `main`; without it CI uses a placeholder vault and skips host builds |
| `CACHIX_CACHE` variable + `CACHIX_AUTH_TOKEN` secret | Pushing build results to Cachix |
| `CFG_HELPER_CLIENT_ID` variable + `CFG_HELPER_APP_PRIVATE_KEY` secret | Weekly `.tack/pins.lock.json` update pull requests (also needs `SSH_PRIVATE_KEY`) |

## Repository map

- [`flake.nix`](flake.nix) loads pinned inputs from [`.tack/pins.toml`](.tack/pins.toml) / [`.tack/pins.lock.json`](.tack/pins.lock.json) via `import ./.tack` and wires the module tree.
- [`modules/flake/hosts.nix`](modules/flake/hosts.nix) defines the current NixOS outputs; [`modules/_hosts/`](modules/_hosts/) contains host-specific settings.
- [`modules/features/`](modules/features/) contains shared features organized by `apps` (including `gaming.nix`), `cli`, `core`, `desktop`, `dev`, `hardware` (including `gamemode.nix`), `security`, `services`, `shell`, and `theme`.
- [`modules/packages/`](modules/packages/) contains local Rust and hardware packages (`nick`, `aorus-fan`, `aorus-mux`, `aorus-laptop`, `opengigabyte`).
- [`modules/_example/module.nix`](modules/_example/module.nix) is a reusable module example. The `_example` directory is excluded from automatic discovery; see [Adding a feature](docs/module-example.md) to adapt it.

Umbreon's storage, persistence, graphics, and boot settings are hardware-dependent. Winpooter assumes WSL is already provisioned; this repository does not provide a WSL provisioning flow. Initial age-identity placement, physical installation, and recovery have not been tested here. Evaluation alone does not verify installation or hardware behavior. See the dedicated guides rather than treating either host as a general-purpose installation recipe.

## Guides

- [Architecture](docs/architecture.md) — flake-parts layout, module classes, host construction, and feature composition.
- [Operations](docs/operations.md) — evaluation, rebuilds, `nick` toolkit usage, host-specific operations, persistence, and recovery.
- [Bare-metal installation](docs/install.md) — Umbreon's machine-specific Disko layout, SSH/age key bootstrap, and destructive provisioning procedure.
- [Secret handling](docs/secrets.md) — private input access, age encryption, `oo7` keyring setup, and secret maintenance.
- [Adding a feature](docs/module-example.md) — examples for extending shared modules.
- [Wrappers](docs/wrappers.md) — `nix-wrapper-modules` patterns, per-host overrides, and platform exclusions.
