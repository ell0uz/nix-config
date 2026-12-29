# Bare-Metal Disk Provisioning (Disko)

> **DESTRUCTIVE OPERATION — INITIAL INSTALL ONLY**
> Running Disko with `--mode destroy,format,mount` **irreversibly wipes the partition table, LUKS headers, and all data** on all target drives.
> **Never** run Disko during routine system updates (`nixos-rebuild switch` is used for day-to-day configuration changes).

## Registered Host Hardware (`modules/flake/disko.nix`)

All target disks are registered in the `hostDisks` attribute set passed to `mkDiskoOutputs` (`modules/_lib/mkdiskooutputs.nix`) inside `modules/flake/disko.nix`. Each host entry generates `flake.diskoConfigurations.<host>` and `flake.nixosModules.disko-<host>`, and uses the `mkLuksBtrfsDisko` builder (`modules/_lib/mkluksbtrfsdisko.nix`) by default. Winpooter is a WSL host and must not be provisioned with this layout.

| Host | Target Device ID (`/dev/disk/by-id/...`) | Layout Builder | Swap Size | Protected / Excluded Drives |
| :--- | :--- | :--- | :--- | :--- |
| `umbreon-v2` | `nvme-ADATA_FALCON_2L02291K6DFL` |  |  |  |
| `nvme-REPLACE_WITH_EX_WINDOWS_NVME_ID` | `mkLuksBtrfsRaid0Disko` | `24G` | None (both NVMe drives striped in RAID 0) |  |

### Adding or Updating a Host

1. Add or edit the host entry in `modules/flake/disko.nix` with `device` (single disk) or `devices` (RAID 0 list, each starting with `/dev/disk/by-id/`), plus optional `swapSize` (defaults to `"24G"`) and `mkDisko`.
2. Import `inputs.self.nixosModules.disko-<host>` in the host's configuration (e.g., `modules/_hosts/<host>/default.nix`), alongside `fileSystems."/persist".neededForBoot = true;` and `fileSystems."/var/log".neededForBoot = true;`.
3. Run `nix flake check` to execute `checks.<system>.disko-layouts`, which verifies:
   * Every target device uses a deterministic `/dev/disk/by-id/` path.
   * No two hosts (or duplicate entries) target the same physical device ID.

* For desktop hosts using SDDM and `oo7` with persistence (`modules/features/security/keyring.nix`), ensure `~/.local/share/keyrings` is persisted under `/persist` (`mode = "0700"`). If using SDDM autologin with LUKS key inheritance (`dendrix.keyring.inheritLuksKey = true`), keep the LUKS passphrase, login password, and `oo7` keyring password aligned; see [Secret Management](secrets.md) and [Operations](operations.md).

---

## Step 1: Mandatory Preflight Verification (Live ISO)

Before running any Disko command, boot into the NixOS Live ISO and verify the physical drive identities and existing contents:

1. **Inspect all NVMe devices, serial numbers, and existing partitions:**

   ```bash
   ls -la /dev/disk/by-id/nvme-*
   lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,LABEL,MOUNTPOINTS
   ```

2. **Confirm every item on this checklist before proceeding:**
   * [ ] **Exact ID match:** Every `/dev/disk/by-id/...` entry in `devices` for `umbreon-v2` exists and points to a whole block device (e.g., `../../nvme0n1`, `../../nvme1n1`), **not** a partition (`-part1`, `-part2`).
   * [ ] **Non-target isolation:** Any external USB installer or backup drive in `lsblk` does **not** match any target path in `modules/flake/disko.nix`.
   * [ ] **Data safety:** Any critical files from Windows, `/persist`, or user directories on either NVMe have already been backed up externally.

---

## Step 2: Partition, Assemble RAID 0, Encrypt, and Format

Once preflight verification is complete, run Disko from the root of your cloned flake repository:

```bash
sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko/latest -- \
  --mode destroy,format,mount \
  --flake .#umbreon-v2
```

Disko will create the GPT partitions, assemble `/dev/md/nixos` (RAID 0), and prompt you to set and confirm the **LUKS2 disk encryption passphrase** for the `nixos` volume.

---

## Step 3: Post-Format Verification (Hibernate Offset & Boot Loader)

Because Disko recreates `/.swapvol/swapfile` from scratch during formatting, verify the physical swapfile offset and clean up old dual-boot entries before installing NixOS:

1. **Verify the Btrfs swapfile `resume_offset`:**

   ```bash
   sudo btrfs inspect-internal map-swapfile -r /mnt/.swapvol/swapfile
   ```

   Update `resume_offset` in `umbreon-v2`'s `boot.kernelParams` to match the printed integer before running `nixos-install`.

2. **Remove Windows EFI Boot Entry:**

   Since Windows is wiped and both drives belong to the RAID 0 array, ensure any old Windows `uuid(...)` entry is removed from `boot.loader.limine.extraEntries` in `umbreon-v2`.

3. **Bootstrap SSH and age keys (Live ISO):**

   Before running `nixos-install` and rebooting, transfer both required keys securely over SSH so no private keys ever touch unencrypted media or the Nix store:

   * **Read-only Git deploy key (for `ell0uz/nix-secrets`):**

     ```bash
     sudo mkdir -p /root/.ssh && sudo chmod 700 /root/.ssh
     # Copy or scp the read-only deploy key into /root/.ssh/id_ed25519
     sudo chmod 600 /root/.ssh/id_ed25519
     ```

   * **Runtime age identity (for secret decryption on boot):**

     ```bash
     sudo mkdir -p /mnt/persist/home/ell/.ssh
     sudo chmod 700 /mnt/persist/home/ell/.ssh
     # Copy or scp the runtime age identity into /mnt/persist/home/ell/.ssh/id_ed25519
     sudo chmod 600 /mnt/persist/home/ell/.ssh/id_ed25519
     sudo chown -R 1000:100 /mnt/persist/home/ell
     ```

4. **Install the configured NixOS system:**

   ```bash
   sudo nixos-install --flake .#umbreon-v2
   ```

   See [Secret Management](secrets.md) and [Operations](operations.md) for post-install secret verification and rotation procedures.

---

## Layout & Recovery Implications

* **RAID 0 Partition & Subvolume Structure (`mkLuksBtrfsRaid0Disko`):**
  * **Disk 0 (`nixos-0`):**
    * `NIXOS` (`1G`, `EF00` FAT32, `fmask=0077,dmask=0077`) $\rightarrow$ mounted at `/boot`
    * `raid-0` (remaining space, `mdadm` RAID 0 member)
  * **Disk 1 (`nixos-1`):**
    * `raid-1` (`100%`, `mdadm` RAID 0 member)
  * **Array (`/dev/md/nixos`, `boot.swraid.enable = true`):**
    * Striped RAID 0 block device encrypted with LUKS2 (`allowDiscards` and `bypassWorkqueues` $\rightarrow$ `/dev/mapper/nixos`) containing a single-device Btrfs filesystem with subvolumes:
      * `/@root` $\rightarrow$ `/` (ephemeral root, `compress=zstd,noatime`)
      * `/@nix` $\rightarrow$ `/nix` (`compress=zstd,noatime`)
      * `/@persist` $\rightarrow$ `/persist` (`compress=zstd,noatime`, requires `neededForBoot = true`)
      * `/@log` $\rightarrow$ `/var/log` (`compress=zstd,noatime`, requires `neededForBoot = true`)
      * `/@swap` $\rightarrow$ `/.swapvol` (`noatime`, contains `swapfile` sized via `swapSize`, default `24G`)
* **Impermanence Rollback (`@root-blank`):** During formatting, `postCreateHook` creates a read-only snapshot `@root-blank` of the empty `@root` subvolume. On boot, previous roots are archived under `@old_roots`, keeping the 5 newest (`keep_newest=5`) and deleting older ones when they are more than 30 days old (`-mtime +30`). Any state that must survive root rollbacks must live under `/persist` (`/@persist`).
* **Hibernation (`suspend-then-hibernate`):** Because `mdadm` presents `/dev/md/nixos` as a single underlying block device to LUKS2 and Btrfs, swapfiles and hibernation work identically to a single-drive layout via `boot.resumeDevice = "/dev/mapper/nixos"` and `resume_offset`. Re-running Disko will reallocate the swapfile and invalidate the recorded `resume_offset`.
* **RAID 0 & LUKS2 Recovery Risk:** RAID 0 stripes data across both NVMe drives with **zero redundancy**, and everything except `/boot` is encrypted inside `/dev/mapper/nixos`. Losing either drive or losing the LUKS2 passphrase renders `/@persist`, `/@nix`, and `/@log` permanently unrecoverable. Keep regular off-machine backups of `/persist` and secret keys.
