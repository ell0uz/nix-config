# Secret Management (`agenix` + `mysecrets`)

This repo consumes encrypted `.age` files and `agenix-rules.nix` from the private vault [`ell0uz/nix-secrets`](https://github.com/ell0uz/nix-secrets) via the `mysecrets` flake input (`git+ssh://git@github.com/ell0uz/nix-secrets.git?shallow=1`, `flake = false`).

> **Security note:** Making `nix-secrets` private only controls Git access—it is **not** encryption. All secrets are `age`-encrypted at rest and decrypted to `/run/agenix` during NixOS activation. **If any plaintext secret, private key, or token ever leaks into Git, CI logs, or `/nix/store`, rotate/revoke it immediately** (deleting files or rewriting Git history is not enough).

---

## Access Model

* **Local rebuilds:** Uses your personal SSH key (`~/.ssh/id_ed25519`) registered on GitHub (`ell0uz`) via `ssh-agent`. Never put tokens or keys in `.nix` files or store paths.
* **CI (`flake.lock` updates / secret-reading jobs):** Uses a read-only Deploy Key on `ell0uz/nix-secrets` paired with `SSH_PRIVATE_KEY` in this repo's GitHub Actions secrets (`webfactory/ssh-agent`).
* **Non-secret checks:** Formatting and evaluations that do not reference `${mysecrets}` run without private repo access.

---

## Identities & Recipients

* **User key (encrypt / rekey):** `~/.ssh/id_ed25519` (listed in `agenix-rules.nix`).
* **Host keys (runtime decryption):** `/etc/ssh/ssh_host_ed25519_key` on `winpooter` and `umbreon` (their `.pub` keys are listed in `agenix-rules.nix`).

---

## Adding, Updating, or Rekeying Secrets

1. **Edit in `nix-secrets`:** Update `agenix-rules.nix` if adding a secret or changing recipients (`winpooter`, `umbreon`, or your user key), then encrypt/edit the `.age` file:
   ```bash
   agenix -e path/to/secret.age -r agenix-rules.nix
