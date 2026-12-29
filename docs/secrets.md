# Secret Management (`sops-nix` + `mysecrets`)

Encrypted secrets (`secrets.yaml`, holding the `user-password` and `nix-access-token` keys) and the recipient rules (`.sops.yaml`) live in the private vault [`ell0uz/nix-secrets`](https://github.com/ell0uz/nix-secrets) and are consumed in `nix-config` via the `mysecrets` flake input (`git+ssh://git@github.com/ell0uz/nix-secrets.git?shallow=1`, `flake = false`). [`modules/features/core/secrets.nix`](../modules/features/core/secrets.nix) sets `sops.defaultSopsFile` to `${mysecrets}/secrets.yaml`.

> **Security note:** Making `nix-secrets` private only restricts Git access—it is **not** encryption. All secret values are `sops`/`age`-encrypted at rest and decrypted by sops-nix at activation time: `user-password` to `/run/secrets-for-users/user-password` (`neededForUsers`, before users are created) and `nix-access-token` to `/run/secrets/nix-access-token`. **If a plaintext secret, private key, or token ever leaks into Git, CI logs, or `/nix/store`, rotate/revoke it immediately**—deleting files or rewriting Git history is not enough.

---

## Access & Recipients (`.sops.yaml`)

Never place private keys, tokens, or plaintext secrets inside `.nix` files or Nix store paths.

Recipients are SSH ed25519 public keys (`ssh-ed25519 ...`), which sops encrypts to natively through age. The matching SSH private keys decrypt them: sops-nix reads the key at `sops.age.sshKeyFile` during activation, and the `sops` CLI uses `~/.ssh/id_ed25519` by default (override with `SOPS_AGE_SSH_PRIVATE_KEY_FILE`). Do not use `sops.age.sshKeyPaths` here: it converts the key to an age X25519 identity, which never matches native SSH recipients.

* **`key` (primary user/host identity):** Used locally (`~/.ssh/id_ed25519`) to edit/re-encrypt secrets, push/pull `nix-secrets`, and decrypt at runtime on `winpooter` / `umbreon` via `sops.age.sshKeyFile`.
* **`recoveryKey` (offline recovery recipient):** Included in every sops file so secrets can still be decrypted if the primary device/key is lost. Keep the private `recoveryKey` in an offline encrypted backup (password manager / offline USB)—never leave the only copy on the target machine.
* **`ciKey` (`nix-secrets-ro`):** Read-only GitHub Deploy Key on `ell0uz/nix-secrets` paired with `SSH_PRIVATE_KEY` in `nix-config` Actions secrets (`webfactory/ssh-agent`). Used to fetch `mysecrets` for `.tack/pins.lock.json` updates/checks. *(Remove `ciKey` from `.sops.yaml` and run `sops updatekeys secrets.yaml` if CI only fetches `mysecrets` and never needs to decrypt secret payloads.)*
* **Flake input access is separate from decryption:** this flake pins `mysecrets` in `.tack/pins.toml` (loaded by `flake.nix` via `import ./.tack`), and `modules/features/core/secrets.nix` references paths inside that input. sops-nix also validates `secrets.yaml` at evaluation/build time (`sops.validateSopsFiles`), so an evaluation or build needs SSH read access to the private `ell0uz/nix-secrets` repository to fetch the input, even if it never decrypts a secret value. Do not assume that public access to `nix-config` is enough; confirm which inputs a particular check resolves.
* **Live installer Git key:** during a bare-metal Umbreon install, place the read-only SSH deploy key for `ell0uz/nix-secrets` at `/root/.ssh/id_ed25519` (with GitHub's host key in `/root/.ssh/known_hosts`) so `sudo nixos-install` can fetch the private flake input as `root`; see [Bare-metal installation](install.md). This key grants Git access only and does not, by itself, decrypt sops-encrypted secrets.
* **Decryption is a separate capability:** fetching the vault returns only ciphertext. Runtime decryption requires an authorized SSH ed25519 private key at the configured `sops.age.sshKeyFile` path. On Umbreon this is `/persist/home/<user>/.ssh/id_ed25519`; on Winpooter it is `/home/<user>/.ssh/id_ed25519`. Git access and decryption are separate checks; the same SSH key may be authorized for both, but repository access alone does not grant decryption.

## Automated Pin-Update Pull Requests

When `GITHUB_TOKEN` creates or updates a pull request, GitHub can create workflow runs for the `opened`, `synchronize`, and `reopened` pull-request events, but those runs require approval by a user with write access. The pin-update workflow (`.github/workflows/update-pins-lock.yaml`) instead uses a dedicated GitHub App installation token, allowing the secret-free `ci-pr.yaml` checks to run automatically without that approval. An operator can run the updater for an existing automation PR; when it updates the PR branch, the resulting `synchronize` event starts those checks without closing and reopening the PR. The updater itself does not run for `pull_request` or `pull_request_target` contexts.

Create a GitHub App installed only on this repository with **Contents: read and write**, **Issues: read and write**, and **Pull requests: read and write** permissions. Configure the repository variable `CFG_HELPER_CLIENT_ID` with its Client ID and the Actions secret `CFG_HELPER_APP_PRIVATE_KEY` with its private key. The workflow requests only write access to those three permissions, limited to this repository; the token is revoked after the job.

The workflow's `GITHUB_TOKEN` is read-only; only the short-lived App installation token receives write access, and only the update job creates it. Neither workflow needs `id-token: write`: the Nix installer and Hestia use the normal GitHub/runtime tokens, and the update job authenticates as the App with its private key.

## Cache Publishing

Set the repository variable `CACHIX_CACHE` to the cache name and `CACHIX_AUTH_TOKEN` as a repository Actions secret with write access only to that cache. The Cachix setup/push steps run on `main` for pushes, manual dispatches, or workflow calls, and only when both are set. Pull-request validation uses `ci-pr.yaml`, builds without Cachix credentials, and disables checkout credential persistence. Do not add `SSH_PRIVATE_KEY` or `CACHIX_AUTH_TOKEN` to that workflow.

Hestia's separate GitHub Actions cache uses the runner-provided runtime token, not `CACHIX_AUTH_TOKEN` or OIDC; it is not the Cachix cache. If Hestia is used in a PR workflow, GitHub scopes cache writes to that PR and prevents them from changing the default branch's cache. The current PR workflow does not use Hestia. Hestia jobs request only `actions: read` for eviction checks; the GC job alone requests `actions: write` to delete stale cache entries.

The repository setting that allows `GITHUB_TOKEN` to create pull requests does not remove GitHub's event-suppression behavior and is not required for this App-token approach.

---

## Adding, Updating, or Rekeying Secrets

1. **Edit in `nix-secrets`:** Edit the secret file with `sops` (available in the devshell and on every host):

   ```bash
   sops secrets.yaml
   ```

   To add a secret, add a new key in the editor and declare it in `modules/features/core/secrets.nix` as `sops.secrets.<name>`. To change recipients, add the `ssh-ed25519 ...` public key to `.sops.yaml` and re-encrypt:

   ```bash
   sops updatekeys secrets.yaml
   ```

   Run these from an authorized checkout of the private vault. The editor receives plaintext while editing; do not copy it into shell commands, logs, or the public configuration repository. Commit and push only the encrypted file and intended `.sops.yaml` changes to the private vault.

2. **Update the locked input in `nix-config`:** after the vault change is available remotely, update the pinned `mysecrets` revision from the root of `nix-config`:

   ```bash
   tack update mysecrets
   # or: just upp mysecrets
   ```

   Review the resulting `.tack/pins.lock.json` change and include it with the configuration change. This requires SSH read access to the private vault. An unchanged lock continues to select the previously locked vault revision.

3. **Evaluate and activate cautiously:** evaluate the intended host and follow the common rebuild workflow in [Operations](operations.md). Runtime activation additionally requires the host's SSH ed25519 identity at the configured path. If access or decryption fails, diagnose that distinction rather than copying plaintext secrets into the flake.

When rotating recipients, ensure the affected ciphertext is re-encrypted for the intended recipients (`sops updatekeys`) before removing an old recipient. `sops updatekeys` keeps the existing data key, so after removing a recipient also run `sops rotate --in-place secrets.yaml` and rotate the secret values themselves; the removed key can still decrypt older revisions in git history. Preserve the offline recovery identity and verify that the replacement identity can decrypt before relying on it. Do not store recovery private keys on the host as the sole backup.

---

## Secret Service Keyring (`oo7`) & Autologin

`oo7-daemon` provides the D-Bus `org.freedesktop.secrets` service consumed by `libsecret` (`secret-tool`) and desktop/CLI clients. Unlike `sops-nix` (which decrypts declarative system secrets at activation), `oo7` manages user keyring collections at runtime.

### Why PAM Alone Does Not Unlock on Autologin

* `security.pam.services.login.oo7.enable` and `security.pam.services.sddm.oo7.enable` unlock the keyring via `pam_oo7.so` when a user logs in interactively with a password.
* SDDM autologin skips interactive password entry, so PAM cannot pass a login password to `oo7-daemon`.

### Persistence & Credential Auto-Unlock (`oo7.keyring-encryption-password`)

In `modules/features/security/keyring.nix`, persist both keyring state and the encrypted credential directory under `/persist` (`mode = "0700"`):

* `~/.local/share/keyrings`
* `~/.config/credstore.encrypted`

Encrypt the keyring password into the user credential store (`oo7.keyring-encryption-password`):

```bash
mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/credstore.encrypted"
chmod 700 "${XDG_CONFIG_HOME:-$HOME/.config}/credstore.encrypted"
systemd-ask-password -n | systemd-creds encrypt --user --name=oo7.keyring-encryption-password - \
  "${XDG_CONFIG_HOME:-$HOME/.config}/credstore.encrypted/oo7.keyring-encryption-password"
```
