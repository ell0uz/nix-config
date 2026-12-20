# Operations

Use the host table first: instructions for the bare-metal laptop do not apply to the WSL distribution. Commands below are written for a checkout at the repository root.

## Choose the right host

| Host | Environment | Storage and persistence | Hardware assumptions |
| --- | --- | --- | --- |
| `umbreon` | Bare-metal NixOS laptop | LUKS2 + Btrfs; impermanent `/` recreated from `@root-blank` during boot. `/nix`, `/persist`, `/var/log`, swap, and `/boot` are separate persistent mounts. | **HARDWARE ASSUMPTION:** the Disko device ID, Intel/NVIDIA configuration, Windows EFI entry, and hibernation offset are specific to the currently configured laptop. |
| `winpooter` | NixOS under WSL | No Disko output and no impermanence flag; this host does not run Umbreon's boot-time Btrfs rollback. | **HARDWARE ASSUMPTION:** WSL must already be installed and able to run this NixOS distribution. |

Both outputs currently use `ell` and `x86_64-linux`. See [Architecture](architecture.md) for how the outputs are assembled.

## Interactive toolkit

The repository packages the Rust Ratatui `nick` console as `.#nick` and includes it in the default devshell. From a checkout with Nix flakes enabled and `just` available:

```sh
nix develop
just --list
just nick
```

The `nick-*` recipes map directly to the CLI subcommands: `just nick-hosts`, `just nick-run <id> [--host <host>] [--yes]`, `just nick-guide [topic]`, `just nick-doctor`, and `just nick-init [--force]`. Run `nick --help` for the full command syntax. Outside the devshell, invoke the packaged command with `nix run .#nick -- ...`.

Examples:

```sh
nix run .#nick -- hosts
nix run .#nick -- run eval-host --host umbreon
nix run .#nick -- run build-host --host winpooter
nix run .#nick -- run history
nix run .#nick -- guide recovery
nix run .#nick -- doctor
```

Host names are read from the current `nixosConfigurations` flake output, and host descriptions come from each configuration's `dendrix` options. Evaluation and builds delegate to the existing `just eval-host` and `just build-host` recipes. Rebuild selection supports both outputs, but activation requires Linux with `nixos-rebuild` available and uses `sudo nixos-rebuild switch --flake .#<host>` on the machine where the command is run; selecting a different hostname produces an extra warning and confirmation and does not target a remote machine. Every activation prints the command and requires interactive confirmation.

`maintenance` reuses existing recipes and only allows known operations. It shows the underlying command before formatting, garbage collection, profile-history cleanup, or input updates and requires an interactive confirmation. The GC recipe removes old profile generations, then collects unreachable store paths regardless of file age; `just clean` wipes system and home-manager profile history; `just up` updates `.tack/pins.lock.json`. `test`, `flake-check`, `history`, `inputs`, and `verify-store` are available without those mutation confirmations. Flake evaluation/checks may require SSH access to the private `mysecrets` input; input inspection displays names and locked revisions only.

The `guide` command opens checked-in operations, install, recovery, secrets, architecture, and module documentation. The install guide is read-only: it does not run Disko, partitioning, formatting, `nixos-install`, bootloader commands, or secret-management commands. Umbreon provisioning remains a manual live-ISO process; Winpooter must already exist as a WSL distribution and has no Disko install path. The toolkit never reboots, changes secrets, or prints secret values. Profile-history cleanup, input updates, formatting, and garbage collection are exposed only as explicit maintenance selections with the applicable confirmation; install/storage and secret operations are not exposed at all.

For CI, automation, or redirected output, list hosts and provide explicit choices such as `rebuild --host umbreon --action build` or `maintenance history`. Interactive menus and all activation/mutating confirmations require a terminal and fail with a clear message when one is unavailable; the toolkit never chooses a default host or silently proceeds.

## Common safe change and rebuild workflow

1. Review the intended checkout and changes before evaluating:

   ```sh
   git status --short --branch
   ```

2. From the repository root, run the repository's evaluation test and evaluate the intended host:

   ```sh
   just eval-host umbreon
   # or:
   just eval-host winpooter
   ```

   `just eval-host <host>` evaluates the selected `nixosConfigurations.<host>` to a toplevel derivation path.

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

   `nixos-rebuild` is the standard NixOS activation command; it is not a `just` recipe in this repository. Make sure the machine can fetch the locked private `mysecrets` input; see [Secret handling](secrets.md).

Do not run Disko as part of routine updates. It repartitions/formats storage and is only for deliberate provisioning or replacement; see [Bare-metal installation](install.md).

## Umbreon-only provisioning

> **DESTRUCTIVE — DATA LOSS:** the configured Disko command destroys the selected drive's partition table, LUKS data, and files. It is not a repair or rebuild command.
>
> **HARDWARE ASSUMPTION:** `diskoConfigurations.umbreon` targets `/dev/disk/by-id/nvme-ADATA_FALCON_2L02291K6DFL`. The host also has a separately protected Windows drive. Never proceed based on a device name such as `/dev/nvme0n1` alone.

Follow the mandatory live-ISO preflight, Disko formatting, SSH/age key bootstrap, and `nixos-install` steps in [Bare-metal installation](install.md). Before installing, verify the physical drive, the Windows EFI UUID, and the Btrfs swapfile resume offset against `modules/_hosts/umbreon/default.nix`. The configured `resume_offset` is hardware/filesystem-state dependent and may need updating after formatting.

## Winpooter-only WSL operations

Winpooter is the `nixosConfigurations.winpooter` output and includes the `nixos-wsl` module. Rebuild it from within its already-installed NixOS WSL environment using the common evaluation/build/rebuild sequence above. It does not have a bare-metal Disko configuration, so do not run the Umbreon Disko command against it.

## Secrets and private-input access

There are two separate requirements:

- **Repository read access:** evaluating this flake may need SSH read access to private `ell0uz/nix-secrets` because the `mysecrets` input is declared in `flake.nix` and its paths are referenced by [`modules/features/core/secrets.nix`](../modules/features/core/secrets.nix). Do not assume that access to the public `nix-config` repository alone is sufficient. The CI deploy key described in the existing secret guide is for CI's fetch, not a substitute for an operator's Git access.
- **Secret decryption:** reading the private repository only provides the sops-encrypted `secrets.yaml`. Runtime decryption additionally requires an authorized age identity at the path selected by `dendrix.hasImpermanence`: `/persist/home/ell/.ssh/id_ed25519` on Umbreon, `/home/ell/.ssh/id_ed25519` on Winpooter. Git access and age decryption are distinct capabilities; a key may serve both only if it is authorized for the private repository and its age form is a recipient in the vault's `.sops.yaml`.

sops-nix decrypts the configured secrets at activation: `user-password` to `/run/secrets-for-users` (before users are created) and `nix-access-token` to `/run/secrets`. Avoid printing secret contents or placing plaintext in the repository, shell history, logs, or Nix expressions. See [Secret handling](secrets.md) for recipient, edit, and recovery-key details.

## Umbreon persistence and recovery

On Umbreon with SDDM autologin and **umbriel WM**, `modules/features/desktop/keyring.nix` persists both `~/.local/share/keyrings` and `~/.config/credstore.encrypted` (`mode = "0700"`) under `/persist` so `oo7-daemon` can auto-unlock the keyring collection via `oo7.keyring-encryption-password` without interactive PAM password capture.

Umbreon resets the root Btrfs `@root` subvolume to a snapshot of `@root-blank` on each boot. Its old root is archived below `@old_roots`; the initrd rollback service keeps the 5 newest archived roots and deletes older ones when they are more than 30 days old (`-mtime +30`).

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

- **Secret Service keyring (`oo7`) stays locked after autologin:** verify `~/.local/share/keyrings` and `~/.config/credstore.encrypted` are persisted under `/persist`, confirm `~/.config/credstore.encrypted/oo7.keyring-encryption-password` decrypts with `systemd-creds decrypt --user --name=oo7.keyring-encryption-password`, and inspect `oo7-cli list-collections` and `journalctl --user -u oo7-daemon`. Because **umbriel WM** runs without a graphical prompter by default, avoid interactive/prompted unlock flows that may hang waiting on a GUI prompt.
- **Evaluation says an input cannot be fetched:** verify SSH read access to `ell0uz/nix-secrets` and that the locked input can be fetched. This is distinct from an age decryption failure. Do not solve it by removing the input or embedding secret contents.
- **Secret activation or login fails:** verify the expected private age identity exists at the host-specific path above and is a recipient in the vault's `.sops.yaml`. Inspect unit failures and errors with `systemctl --failed` and `journalctl -b -p err`; do not print `/run/secrets` or `/run/secrets-for-users` contents. On Umbreon, `/persist` must be available early in boot.
- **Umbreon data seems missing after reboot:** confirm whether it was in a configured persistence path. A root rollback intentionally discards unpersisted state; the rollback archive is temporary and auto-pruned.
- **Umbreon hibernation or Windows boot entry fails after storage changes:** compare the active swapfile offset and Windows EFI partition UUID with the values in `modules/_hosts/umbreon/default.nix`. Both are specific to the actual hardware and partitioning.
- **WSL behavior differs from bare metal:** confirm the selected output is `winpooter` and the operation is being run in the intended WSL distribution. The Umbreon bootloader, Disko, and impermanence recovery steps do not apply.

## Validation status

The commands were checked against the current flake output names, `justfile` recipes, and host/module source. **No operational command was executed:** `nix`, `just`, and `nixos-rebuild` are unavailable in the documentation environment. In particular, rebuild activation, Disko provisioning, `nixos-install`, age decryption, hardware behavior, and WSL lifecycle procedures remain unverified.
