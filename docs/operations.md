# Operations & Workflows

## Working with Jujutsu (`jj`)

This repository is tracked with Jujutsu (`jj`) colocated with Git
(`.git` + `.jj`).

- Check working-copy state and recent history:

  ```bash
  jj status
  jj log -n 15
  ```

- Typical change flow (matching existing Conventional Commit style):

  ```bash
  # Inspect diff in the current working-copy revision (@)
  jj diff

  # Describe the current change
  jj describe -m "feat(scope): short description"

  # Move the `main` bookmark when ready and start a fresh working copy
  jj bookmark set main -r @
  jj new
  ```

## Accessing Nix & NixOS-WSL from Windows

When working on Windows, Nix tooling runs inside the `NixOS` WSL2 distribution
(`winpooter`), while the repo may live on the Windows filesystem
(`C:\Users\monyx\Desktop\nix-config` -> `/mnt/c/Users/monyx/Desktop/nix-config`)
or inside WSL.

```powershell
# Launch a WSL shell in the repository
wsl -d NixOS --cd /mnt/c/Users/monyx/Desktop/nix-config

# Run flake checks or formatting directly from PowerShell
wsl -d NixOS --cd /mnt/c/Users/monyx/Desktop/nix-config -- nix fmt -- --ci .
wsl -d NixOS --cd /mnt/c/Users/monyx/Desktop/nix-config -- nix flake check --no-build
```

Inside `NixOS` WSL:

```bash
# Apply winpooter configuration
sudo nixos-rebuild switch --flake .#winpooter
```

> [!NOTE]
> `modules/features/apps/nh.nix` sets `programs.nh.flake = "/home/ell/nix-config"`.
> To use `nh os switch` without passing a path, clone or symlink the repository
> at `~/nix-config`.

## Secrets (`agenix`)

Secrets live in `secrets/` and are configured in `secrets/agenix-rules.nix` and
`modules/features/core/secrets.nix`:

- `secrets/mpassword.age`: Hashed password used for `root` and
  `dendrix.userName` (`users.mutableUsers = false`).
- `secrets/nix-access-token.age`: Included into `nix.conf` via `!include`
  (useful for GitHub API rate limits).

### Identity Key Requirement

Currently, `secrets/agenix-rules.nix` encrypts secrets to the primary user
`ssh-ed25519` public key and a `recoveryKey` (`ssh-ed25519`). Ensure a matching
private key is present **before** running `nixos-install` or
`nixos-rebuild switch`:

- **Impermanent hosts (`umbreon`)**: `/persist/home/ell/.ssh/id_ed25519`
  (mounted with `neededForBoot = true` so Stage 2 activation can decrypt
  `user-password` before Home Manager runs).
- **Standard / WSL hosts (`winpooter`)**: `/home/ell/.ssh/id_ed25519`.

To edit or re-key secrets:

```bash
cd secrets
agenix -e mpassword.age
agenix -r
```

## Bare-Metal Provisioning (`umbreon`)

`umbreon` uses `disko` (`modules/disko.nix`) with GPT + LUKS2 (`nixos`) +
Btrfs subvolumes (`@root`, `@nix`, `@persist`, `@log`, `@swap`) and
`impermanence`.

### 1. Partition & Format with Disko (Live ISO)

> [!CAUTION]
> Verify the target disk before running Disko. Dual-NVMe laptops can swap
> `/dev/nvme0n1` and `/dev/nvme1n1` across boots. Update `device` in
> `modules/disko.nix` to the exact `/dev/disk/by-id/nvme-...` path for the
> Linux drive first.

```bash
ls -l /dev/disk/by-id/nvme-*
sudo nix --experimental-features "nix-command flakes" run \
  github:nix-community/disko/latest -- \
  --mode destroy,format,mount --flake .#umbreon
```

Disko mounts the subvolumes at `/mnt` and creates a read-only `@root-blank`
snapshot for impermanence rollbacks.

### 2. Sync UUIDs, Swap Offset, and Seed SSH Key

After formatting:

1. Check UUIDs with `sudo blkid` and update `boot.initrd.luks.devices."nixos".device`
   and `fileSystems."/boot".device` in `modules/_hosts/umbreon/default.nix`.

2. Obtain the Btrfs swapfile offset for hibernation and update `resume_offset=`
   in `modules/_hosts/umbreon/default.nix`:

   ```bash
   sudo btrfs inspect-internal map-swapfile -r /mnt/.swapvol/swapfile
   ```

3. Copy the `agenix` decryption SSH key to `/mnt/persist/home/ell/.ssh/id_ed25519`
   (`chmod 600`).

4. For initial installation, ensure `boot.loader.limine.secureBoot.enable` is
   `false` until `sbctl` keys are enrolled.

### 3. Install & Enroll Limine Secure Boot

```bash
sudo nixos-install --flake /mnt/persist/home/ell/nix-config#umbreon
```

After booting into `umbreon` (with UEFI Secure Boot in Setup Mode):

```bash
sudo sbctl status
sudo sbctl create-keys
sudo sbctl enroll-keys --microsoft
```

Then set `boot.loader.limine.secureBoot.enable = true;` in
`modules/_hosts/umbreon/default.nix` and run
`sudo nixos-rebuild switch --flake .#umbreon`. `/var/lib/sbctl` is persisted
under `/persist/var/lib/sbctl`.

## Impermanence Rollback Behavior

On every boot of an impermanent host (`hasImpermanence && !isWSL`),
`boot.initrd.systemd.services.rollback` in
`modules/features/core/impermanence.nix` runs after LUKS unlock and hibernation
resume checks (`local-fs-pre.target`) and before `sysroot.mount`:

1. Archives the previous `@root` subvolume under `/@old_roots/<timestamp>`.
2. Deletes archived `@old_roots/*` subvolumes older than 30 days (`-mtime +30`).
3. Recreates `@root` from the pristine `@root-blank` snapshot.
