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

# Documentation

- [Architecture](docs/architecture.md) — flake-parts layout, module classes, host construction, and feature composition.
- [Operations](docs/operations.md) — safe evaluation, rebuild, provisioning, persistence, and recovery workflows for both hosts.
- [Disk provisioning](docs/disko.md) — the Umbreon disk layout and destructive install-time Disko procedure.
- [Secrets](docs/secrets.md) — private input access, age encryption, and secret maintenance.
- [Adding a feature](docs/module-example.md) — examples for extending shared modules.
