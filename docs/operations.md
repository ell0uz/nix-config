# Operations

Use the host table first: instructions for the bare-metal laptop do not apply to the WSL distribution. Commands below are written for a checkout at the repository root.

## Choose the right host

| Host | Environment | Storage and persistence | Hardware assumptions |
| --- | --- | --- | --- |
| `umbreon` | Bare-metal NixOS laptop | LUKS2 + Btrfs; impermanent `/` recreated from `@root-blank` during boot. `/nix`, `/persist`, `/var/log`, swap, and `/boot` are separate persistent mounts. | **HARDWARE ASSUMPTION:** the Disko device ID, Intel/NVIDIA configuration, Windows EFI entry, and hibernation offset are specific to the currently configured laptop. |
| `winpooter` | NixOS under WSL | No Disko output and no impermanence flag; this host does not run Umbreon's boot-time Btrfs rollback. | **HARDWARE ASSUMPTION:** WSL must already be installed and able to run this NixOS distribution. |

Both outputs currently use `ell` and `x86_64-linux`. See [Architecture](architecture.md) for how the outputs are assembled.

## Common safe change and rebuild workflow

1. Review the intended checkout and changes before evaluating:

   ```sh
   git status --short --branch
   ```

2. From the repository root, run the repository's evaluation test and evaluate the intended host:

   ```sh
   just test
   just eval-host umbreon
   # or:
   just eval-host winpooter
   ```

   `just test` evaluates `evalTests`; it is not a full build or a hardware test. `just eval-host <host>` evaluates the selected `nixosConfigurations.<host>` to a toplevel derivation path.

3. Optionally build the system closure without activating it:

   ```sh
   just build-host umbreon
   # or:
   just build-host winpooter
   ```

4. Only after reviewing the diff and successful evaluation/build, activate the intended host:

   ```sh
   sudo nixos-rebuild switch --flake .#umbreon
   # or:
   sudo nixos-rebuild switch --flake .#winpooter
   ```

   `nixos-rebuild` is the standard NixOS activation command; it is not a `just` recipe in this repository. **NOT TESTED HERE:** activation and reboot behavior are not verified by evaluating or building a derivation. Make sure the machine can fetch the locked private `mysecrets` input; see [Secret handling](secrets.md).

Do not run Disko as part of routine updates. It repartitions/formats storage and is only for deliberate provisioning or replacement; see [Disk provisioning](disko.md).

## Umbreon-only provisioning

> **DESTRUCTIVE — DATA LOSS:** the configured Disko command destroys the selected drive's partition table, LUKS data, and files. It is not a repair or rebuild command.
>
> **HARDWARE ASSUMPTION:** `diskoConfigurations.umbreon` targets `/dev/disk/by-id/nvme-ADATA_FALCON_2L02291K6DFL`. The host also has a separately protected Windows drive. Never proceed based on a device name such as `/dev/nvme0n1` alone.
>
> **NOT TESTED HERE:** provisioning, encryption, EFI boot, hibernation, and installation were not run in this environment.

Follow the mandatory live-ISO preflight, Disko formatting, and post-format checks in [Disk provisioning](disko.md). Before installing, verify the physical drive, the Windows EFI UUID, and the Btrfs swapfile resume offset against `modules/_hosts/umbreon/default.nix`. The configured `resume_offset` is hardware/filesystem-state dependent and may need updating after formatting.

The repository's NixOS output is `nixosConfigurations.umbreon`; after Disko has mounted the intended filesystems at `/mnt`, the standard installer command is:

```sh
sudo nixos-install --flake .#umbreon
```

**NOT TESTED HERE:** this install command is documented as the next step after Disko, but installation has not been exercised. The private `mysecrets` input must be fetchable during evaluation, and the configured age identity must be available at the target's runtime path (`/persist/home/ell/.ssh/id_ed25519`). The initial secure provisioning of that identity is intentionally not automated or specified here; do not copy private keys into the Nix store or proceed without a secure, verified key setup.

## Winpooter-only WSL operations

Winpooter is the `nixosConfigurations.winpooter` output and includes the `nixos-wsl` module. Rebuild it from within its already-installed NixOS WSL environment using the common evaluation/build/rebuild sequence above. It does not have a bare-metal Disko configuration, so do not run the Umbreon Disko command against it.

**NOT TESTED HERE:** WSL installation/import, Windows-side distribution management, shutdown/restart behavior, and Windows integration were not tested. This repository configures the NixOS side; it does not provide a WSL provisioning command.

## Secrets and private-input access

There are two separate requirements:

- **Repository read access:** evaluating this flake may need SSH read access to private `ell0uz/nix-secrets` because the `mysecrets` input is declared in `flake.nix` and its paths are referenced by [`modules/features/core/secrets.nix`](../modules/features/core/secrets.nix). Do not assume that access to the public `nix-config` repository alone is sufficient. The CI deploy key described in the existing secret guide is for CI's fetch, not a substitute for an operator's Git access.
- **Secret decryption:** reading the private repository only provides the age-encrypted files. Runtime decryption additionally requires an authorized age identity at the path selected by `dendrix.hasImpermanence`: `/persist/home/ell/.ssh/id_ed25519` on Umbreon, `/home/ell/.ssh/id_ed25519` on Winpooter. Git access and age decryption are distinct capabilities; a key may serve both only if it is authorized for the private repository and is an age recipient.

The configured secret files are decrypted to `/run/agenix` at activation. Avoid printing secret contents or placing plaintext in the repository, shell history, logs, or Nix expressions. See [Secret handling](secrets.md) for recipient, edit, and recovery-key details.

## Umbreon persistence and recovery

Umbreon resets the root Btrfs `@root` subvolume to a snapshot of `@root-blank` on each boot. Its old root is archived below `@old_roots`; the initrd rollback service deletes archived roots older than 30 days. This is **not** a backup or a way to recover arbitrary user data. Anything that must survive this reset must be under a configured persistence path. The baseline user paths and feature-specific application/system paths are declared in `modules/features/core/impermanence.nix` and the individual feature modules. Unlisted files in the ephemeral root or home may be lost at reboot.

The LUKS2 volume encrypts the Btrfs data; losing its passphrase can make `/persist`, `/nix`, and `/var/log` unrecoverable. Keep independent backups of important persistent files and a secure recovery age key. The root rollback's 30-day archive cleanup is automatic, so do not treat archived roots as durable backups.

For a failed configuration that still boots, inspect the system generation history with:

```sh
just history
```

Then switch to the previous system generation using the standard NixOS rollback operation:

```sh
sudo nixos-rebuild switch --rollback
```

**NOT TESTED HERE:** generation rollback and the Limine boot menu were not exercised. If the machine cannot boot, selecting a prior boot entry may help, but recoverability depends on the state of `/boot`, the LUKS passphrase, and the stored generation. Do not delete Btrfs subvolumes or re-run Disko as a recovery attempt.

## Troubleshooting

- **Evaluation says an input cannot be fetched:** verify SSH read access to `ell0uz/nix-secrets` and that the locked input can be fetched. This is distinct from an age decryption failure. Do not solve it by removing the input or embedding secret contents.
- **Secret activation or login fails:** verify the expected private age identity exists at the host-specific path above and is authorized by the vault's agenix rules. Inspect unit failures and errors with `systemctl --failed` and `journalctl -b -p err`; do not print `/run/agenix` contents. On Umbreon, `/persist` must be available early in boot.
- **Umbreon data seems missing after reboot:** confirm whether it was in a configured persistence path. A root rollback intentionally discards unpersisted state; the rollback archive is temporary and auto-pruned.
- **Umbreon hibernation or Windows boot entry fails after storage changes:** compare the active swapfile offset and Windows EFI partition UUID with the values in `modules/_hosts/umbreon/default.nix`. Both are specific to the actual hardware and partitioning.
- **WSL behavior differs from bare metal:** confirm the selected output is `winpooter` and the operation is being run in the intended WSL distribution. The Umbreon bootloader, Disko, and impermanence recovery steps do not apply.

## Validation status

The commands were checked against the current flake output names, `justfile` recipes, and host/module source. **No operational command was executed:** `nix`, `just`, and `nixos-rebuild` are unavailable in the documentation environment. In particular, rebuild activation, Disko provisioning, `nixos-install`, age decryption, hardware behavior, and WSL lifecycle procedures remain unverified.
