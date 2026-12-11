# Secret Management (`agenix` + `mysecrets`)

Encrypted secrets (`user-password.age`, `nix-access-token.age`) and `agenix-rules.nix` live in the private vault [`ell0uz/nix-secrets`](https://github.com/ell0uz/nix-secrets) and are consumed in `nix-config` via the `mysecrets` flake input (`git+ssh://git@github.com/ell0uz/nix-secrets.git?shallow=1`, `flake = false`).

> **Security note:** Making `nix-secrets` private only restricts Git access—it is **not** encryption. All secrets are `age`-encrypted at rest and decrypted to `/run/agenix` at activation time. **If a plaintext secret, private key, or token ever leaks into Git, CI logs, or `/nix/store`, rotate/revoke it immediately**—deleting files or rewriting Git history is not enough.

---

## Access & Recipients (`agenix-rules.nix`)

Never place private keys, tokens, or plaintext secrets inside `.nix` files or Nix store paths.

* **`key` (primary user/host identity):** Used locally via `ssh-agent` (`~/.ssh/id_ed25519`) to encrypt/rekey secrets, push/pull `nix-secrets`, and decrypt at runtime on `winpooter` / `umbreon` (point `age.identityPaths` to this key path if not using `/etc/ssh/ssh_host_ed25519_key`).
* **`recoveryKey` (offline recovery recipient):** Encrypted into every `.age` file so secrets can still be decrypted if the primary device/key is lost. Keep the private `recoveryKey` in an offline encrypted backup (password manager / offline USB)—never leave the only copy on the target machine.
* **`ciKey` (`nix-secrets-ro`):** Read-only GitHub Deploy Key on `ell0uz/nix-secrets` paired with `SSH_PRIVATE_KEY` in `nix-config` Actions secrets (`webfactory/ssh-agent`). Used to fetch `mysecrets` for `flake.lock` updates/checks. *(Remove `ciKey` from `publicKeys` in `agenix-rules.nix` if CI only fetches `mysecrets` and never needs to decrypt secret payloads.)*
* **Non-secret checks:** Formatting and evaluations that do not reference `${mysecrets}` run without private repo access.

## Automated Flake-Update Pull Requests

When `GITHUB_TOKEN` creates or updates a pull request, GitHub can create workflow runs for the `opened`, `synchronize`, and `reopened` pull-request events, but those runs require approval by a user with write access. The flake-update workflow instead uses a dedicated GitHub App installation token, allowing the secret-free `ci-pr.yaml` checks to run automatically without that approval. An operator can run the updater for an existing automation PR; when it updates the PR branch, the resulting `synchronize` event starts those checks without closing and reopening the PR. The updater itself does not run for `pull_request` or `pull_request_target` contexts.

Create a GitHub App installed only on `ell0uz/nix-config` with **Contents: read and write**, **Issues: read and write**, and **Pull requests: read and write** permissions. Configure the repository variable `FLAKE_UPDATE_APP_ID` with its App ID and the Actions secret `FLAKE_UPDATE_APP_PRIVATE_KEY` with its private key. The workflow requests only write access to those three permissions, limited to this repository; the token is revoked after the job.

The workflow's `GITHUB_TOKEN` is read-only; only the short-lived App installation token receives write access, and only the update job creates it. Neither workflow needs `id-token: write`: the Nix installer and Hestia use the normal GitHub/runtime tokens, and the update job authenticates as the App with its private key.

## Cache Publishing

Set `CACHIX_AUTH_TOKEN` as a repository Actions secret with write access only to the `ell-nixos-config` Cachix cache. The Cachix setup/push steps run only from `ell0uz/nix-config` on `main` for pushes, manual dispatches, or workflow calls. Pull-request validation uses `ci-pr.yaml`, builds without Cachix credentials, and disables checkout credential persistence. Do not add `SSH_PRIVATE_KEY` or `CACHIX_AUTH_TOKEN` to that workflow.

Hestia's separate GitHub Actions cache uses the runner-provided runtime token, not `CACHIX_AUTH_TOKEN` or OIDC; it is not the Cachix cache. If Hestia is used in a PR workflow, GitHub scopes cache writes to that PR and prevents them from changing the default branch's cache. The current PR workflow does not use Hestia. Hestia jobs request only `actions: read` for eviction checks; the GC job alone requests `actions: write` to delete stale cache entries.

The repository setting that allows `GITHUB_TOKEN` to create pull requests does not remove GitHub's event-suppression behavior and is not required for this App-token approach.

---

## Adding, Updating, or Rekeying Secrets

1. **Edit in `nix-secrets`:** Update `agenix-rules.nix` if adding a new `.age` file or changing keys (`key`, `recoveryKey`, etc.), then edit/encrypt the secret:

   ```bash
   agenix -e user-password.age -r agenix-rules.nix
   ```
