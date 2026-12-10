# Bare-Metal Disk Provisioning (Disko)

> **DESTRUCTIVE OPERATION — INITIAL INSTALL ONLY**
> Running Disko with `--mode destroy,format,mount` **irreversibly wipes the partition table, LUKS headers, and all data** on the target drive.
> **Never** run Disko during routine system updates (`nixos-rebuild switch` is used for day-to-day configuration changes).

## Registered Host Hardware (`modules/disko.nix`)

All target disks are defined in `hostDisks` inside `modules/disko.nix` using deterministic `/dev/disk/by-id/` paths (never volatile `/dev/nvme0n1` names, which can swap across boots).

| Host | Target Device ID (`/dev/disk/by-id/...`) | Swap Size | Protected / Excluded Drives |
| :--- | :--- | :--- | :--- |
| `umbreon` | `nvme-ADATA_FALCON_2L02291K6DFL` | `24G` | Secondary NVMe (Windows drive — **DO NOT TOUCH**) |

*(To add a new host, add an entry to `hostDisks` in `modules/disko.nix` and run `nix flake check` to verify the device path is unique.)*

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
   * [ ] **Non-target isolation:** Other drives in `lsblk` (such as a dual-boot Windows NVMe with `ntfs` or Microsoft Reserved partitions) do **not** match the target ID in `modules/disko.nix`.
   * [ ] **Data safety:** Any critical files in `/persist` or user directories on the target drive have already been backed up externally.

*(If you replaced the SSD in an existing machine, update its `device` path in `hostDisks` inside `modules/disko.nix` before continuing.)*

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

## Layout & Recovery Implications

* **Partition & Subvolume Structure:**
  * `NIXOS` (`1G`, `EF00` FAT32) $\rightarrow$ mounted at `/boot`
  * `luks` (remaining space, LUKS2 $\rightarrow$ `/dev/mapper/nixos`, Btrfs) with subvolumes:
    * `/@root` $\rightarrow$ `/` (ephemeral root)
    * `/@nix` $\rightarrow$ `/nix`
    * `/@persist` $\rightarrow$ `/persist`
    * `/@log` $\rightarrow$ `/var/log`
    * `/@swap` $\rightarrow$ `/.swapvol` (contains `swapfile`)
* **Impermanence Rollback (`@root-blank`):** During formatting, `postCreateHook` creates a read-only snapshot `@root-blank` of the empty `@root` subvolume. Any state that must survive root rollbacks must live under `/persist` (`/@persist`).
* **LUKS2 Passphrase Recovery:** Everything except `/boot` is encrypted inside `/dev/mapper/nixos`. There is no recovery backdoor—losing the LUKS2 passphrase renders `/@persist`, `/@nix`, and `/@log` permanently unrecoverable.
