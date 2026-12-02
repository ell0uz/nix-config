<!-- rumdl-disable-file -->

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

Modular NixOS and Home Manager configuration using the **dendritic pattern** (`flake-parts` + `import-tree`), `agenix` for encrypted secrets, `disko` + `impermanence` for ephemeral Btrfs root, and `nixos-wsl` for Windows Subsystem for Linux.

## Documentation

- [Architecture & Module System](docs/architecture.md) — `flake-parts`, `import-tree`, `mkHost`, `dendrix` host flags, feature aspects, overlays, and CI.
- [Operations & Workflows](docs/operations.md) — WSL + NixOS commands, Jujutsu (`jj`) workflow, `agenix` secrets, `disko` + `impermanence` provisioning, and Limine Secure Boot (`sbctl`).

## Hosts

| Host | Platform | State Version | Key Flags (`dendrix`) | Description |
| --- | --- | --- | --- | --- |
| `winpooter` | `x86_64-linux` (WSL2) | `26.05` | `isWSL = true` | NixOS-WSL environment via `nixos-wsl` |
| `umbreon` | `x86_64-linux` | `26.11` | `hasIntel`, `hasNvidia`, `hasImpermanence` | Gigabyte/AORUS laptop with LUKS2, Btrfs impermanence, Limine, Plasma 6 + Umbriel/Noctalia |

## Repository Layout

```text
.
├── .github/workflows/       # CI (Hestia + Cachix), weekly flake.lock updates, cache GC
├── docs/                    # Architecture and operational guides
├── modules/
│   ├── _example/            # Template for creating new dendritic feature modules
│   ├── _hosts/              # Per-host configs (skipped by import-tree via `_` prefix)
│   ├── _lib/                # mkHost builder and typed `dendrix` options
│   ├── features/            # Auto-imported NixOS & Home Manager aspects (apps, core, desktop, dev, hardware, security, services)
│   ├── overlays/            # Custom kernel driver overlays/packages (aorus-laptop, opengigabyte)
│   ├── devshell.nix         # Dev shell (statix, deadnix, vulnix, just, cachix)
│   ├── disko.nix            # Declarative LUKS2 + Btrfs partition layout for `umbreon`
│   ├── formatter.nix        # treefmt-nix (nixfmt-rs, statix, deadnix, rumdl, yamlfmt, shfmt, typos)
│   ├── hosts.nix            # `flake.nixosConfigurations` definitions via `mkHost`
│   ├── hydrajobs.nix        # `.#hydraJobs` evaluated/built by CI
│   ├── modules.nix          # Enables `flake-parts.flakeModules.modules`
│   └── system.nix           # Supported `systems` for `perSystem` outputs
├── secrets/                 # `agenix` rules and `.age` encrypted secrets
├── flake.nix                # Flake inputs, substituters, and `import-tree ./modules` entry point
└── flake.lock               # Locked dependency revisions
```

## Quick Commands

Run these from NixOS-WSL (or directly on a NixOS host):

```bash
# Inspect flake outputs
nix flake show

# Evaluate and check formatting/linters without building full OS closures
nix flake check --no-build
nix fmt -- --ci .

# Format repository files
nix fmt

# Enter the development shell (statix, deadnix, vulnix, just, cachix)
nix develop

# Rebuild a host (or use `nh os switch` when flake is at ~/nix-config)
sudo nixos-rebuild switch --flake .#winpooter
sudo nixos-rebuild switch --flake .#umbreon
```

With Jujutsu (`jj`) for VCS:

```bash
jj status
jj log -n 10
jj describe -m "type(scope): summary"
jj new
```
