# Bare-Metal Disk Provisioning (Disko)

> **DESTRUCTIVE OPERATION — INITIAL INSTALL ONLY**
> Running Disko with `--mode destroy,format,mount` **irreversibly wipes the partition table, LUKS headers, and all data** on the target drive.
> **Never** run Disko during routine system updates (`nixos-rebuild switch` is used for day-to-day configuration changes).

## Registered Host Hardware (`modules/flake/disko.nix`)

All target disks are registered in the `hostDisks` attribute set passed to `mkDiskoOutputs` (`modules/_lib/mkdiskooutputs.nix`) inside `modules/flake/disko.nix`. Each host entry generates `flake.diskoConfigurations.<host>` and `flake.nixosModules.disko-<host>`, and uses the `mkLuksBtrfsDisko` builder (`modules/_lib/mkluksbtrfsdisko.nix`) by default. **At present only `umbreon` has a Disko output.** Winpooter is a WSL host and must not be provisioned with this layout.

| Host | Target Device ID (`/dev/disk/by-id/...`) | Layout Builder | Swap Size | Protected / Excluded Drives |
| :--- | :--- | :--- | :--- | :--- |
| `umbreon` | `nvme-ADATA_FALCON_2L02291K6DFL` | `mkLuksBtrfsDisko` | `24G` | Secondary NVMe (Windows drive — **DO NOT TOUCH**) |

### Adding or Updating a Host

1. Add or edit the host entry in `modules/flake/disko.nix` with `device` (must start with `/dev/disk/by-id/`) and optional `swapSize` (defaults to `"24G"`) or `mkDisko`.
2. Import `inputs.self.nixosModules.disko-<host>` in the host's configuration (e.g., `modules/_hosts/<host>/default.nix`), alongside `fileSystems."/persist".neededForBoot = true;` and `fileSystems."/var/log".neededForBoot = true;`.
3. Run `nix flake check` to execute `checks.<system>.disko-layouts`, which verifies:
   * Every `device` uses a deterministic `/dev/disk/by-id/` path.
   * No two hosts target the same physical device ID.

* For desktop hosts using SDDM and `oo7` with persistence (`modules/features/security/keyring.nix`), ensure `~/.local/share/keyrings` is persisted under `/persist` (`mode = "0700"`). If using SDDM autologin with LUKS key inheritance (`dendrix.keyring.inheritLuksKey = true`), keep the LUKS passphrase, login password, and `oo7` keyring password aligned; see [Secret Management](secrets.md) and [Operations](operations.md).

---

## Step 1: Mandatory Preflight Verification (Live ISO)

Before running any Disko command, boot into the NixOS Live ISO and verify the physical drive identity and existing contents:

1. **Inspect all NVMe devices, serial numbers, and existing partitions:**

   ```bash
   ls -la /dev/disk/by-id/nvme-*
   lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,LABEL,MOUNTPOINTS
   ```

2. **Confirm every item on this checklist before proceeding:**
   * [ ] **Exact ID match:** The `/dev/disk/by-id/...` entry for your target host exists and points to a whole block device (e.g., `../../nvme0n1`), **not** a partition (`-part1`, `-part2`).
   * [ ] **Non-target isolation:** Other drives in `lsblk` (such as a dual-boot Windows NVMe with `ntfs` or Microsoft Reserved partitions) do **not** match the target `device` path in `modules/flake/disko.nix`.
   * [ ] **Data safety:** Any critical files in `/persist` or user directories on the target drive have already been backed up externally.

*(If you replaced the SSD in an existing machine, update its `device` path in `modules/flake/disko.nix` and run `nix flake check` before continuing.)*

---

## Step 2: Partition, Encrypt, and Format

Once preflight verification is complete, run Disko from the root of your cloned flake repository (replace `<host>` with the target host name, e.g., `umbreon`):

```bash
sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko/latest -- \
  --mode destroy,format,mount \
  --flake .#<host>
```

You will be prompted to set and confirm the **LUKS2 disk encryption passphrase** for the `nixos` volume.

---

## Step 3: Post-Format Verification (Hibernate Offset & Windows EFI)

Because Disko recreates `/.swapvol/swapfile` from scratch during formatting, verify the physical swapfile offset and dual-boot partition UUID before or immediately after installing NixOS:

1. **Verify the Btrfs swapfile `resume_offset`:**

   ```bash
   sudo btrfs inspect-internal map-swapfile -r /mnt/.swapvol/swapfile
   ```

   Confirm the output matches `resume_offset` in the host's `boot.kernelParams` (e.g., `533760` for `umbreon`). If the offset changed, update `boot.kernelParams` in the host configuration before running `nixos-install`.

2. **Verify the Windows EFI Partition UUID (Dual-Boot Hosts):**

   ```bash
   lsblk -o NAME,PARTUUID,FSTYPE,LABEL
   ```

   Confirm the Windows EFI partition UUID matches the `uuid(...)` entry in `boot.loader.limine.extraEntries`.

3. **Bootstrap SSH and age keys (Live ISO):**

   Before running `nixos-install` and rebooting, transfer both required keys securely over SSH (for example, from your phone over the local network) so no private keys ever touch unencrypted media or the Nix store:

   * **Read-only Git deploy key (for `ell0uz/nix-secrets`):** Place the key in `/root/.ssh/id_ed25519` (or pass `GIT_SSH_COMMAND` to `sudo`) so `sudo nixos-install` can fetch the private flake input as `root`:

     ```bash
     sudo mkdir -p /root/.ssh && sudo chmod 700 /root/.ssh
     # Copy or scp the read-only deploy key into /root/.ssh/id_ed25519
     sudo chmod 600 /root/.ssh/id_ed25519
     ```

   * **Runtime age identity (for secret decryption on boot):** Place the target age/SSH identity directly into the encrypted `/mnt/persist` volume with `ell`'s ownership (`1000:100`):

     ```bash
     sudo mkdir -p /mnt/persist/home/ell/.ssh
     sudo chmod 700 /mnt/persist/home/ell/.ssh
     # Copy or scp the runtime age identity into /mnt/persist/home/ell/.ssh/id_ed25519
     sudo chmod 600 /mnt/persist/home/ell/.ssh/id_ed25519
     sudo chown -R 1000:100 /mnt/persist/home/ell
     ```

4. **Install the configured NixOS system:**

   Once mounts, hardware-specific values, and keys are in place, install the Umbreon configuration:

   ```bash
   sudo nixos-install --flake .#umbreon
   ```

   See [Secret Management](secrets.md) and [Operations](operations.md) for post-install secret verification and rotation procedures.

---

## Layout & Recovery Implications

* **Partition & Subvolume Structure (`mkLuksBtrfsDisko`):**
  * `NIXOS` (`1G`, `EF00` FAT32, `fmask=0077,dmask=0077`) $\rightarrow$ mounted at `/boot`
  * `luks` (remaining space, LUKS2 with `allowDiscards` and `bypassWorkqueues` $\rightarrow$ `/dev/mapper/nixos`, Btrfs) with subvolumes:
    * `/@root` $\rightarrow$ `/` (ephemeral root, `compress=zstd,noatime`)
    * `/@nix` $\rightarrow$ `/nix` (`compress=zstd,noatime`)
    * `/@persist` $\rightarrow$ `/persist` (`compress=zstd,noatime`, requires `neededForBoot = true`)
    * `/@log` $\rightarrow$ `/var/log` (`compress=zstd,noatime`, requires `neededForBoot = true`)
    * `/@swap` $\rightarrow$ `/.swapvol` (`noatime`, contains `swapfile` sized via `swapSize`, default `24G`)
* **Impermanence Rollback (`@root-blank`):** During formatting, `postCreateHook` creates a read-only snapshot `@root-blank` of the empty `@root` subvolume. On boot, previous roots are archived under `@old_roots`, keeping the 5 newest (`keep_newest=5`) and deleting older ones when they are more than 30 days old (`-mtime +30`). Any state that must survive root rollbacks must live under `/persist` (`/@persist`).
* **Hibernation (`suspend-then-hibernate`):** Resuming from swap uses `boot.resumeDevice = "/dev/mapper/nixos"` paired with `resume_offset` pointing to `/.swapvol/swapfile`. Re-running Disko will reallocate the swapfile and can invalidate the recorded `resume_offset`.
* **LUKS2 Passphrase Recovery:** Everything except `/boot` is encrypted inside `/dev/mapper/nixos`. There is no recovery backdoor—losing the LUKS2 passphrase renders `/@persist`, `/@nix`, and `/@log` permanently unrecoverable.
