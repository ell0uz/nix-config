# just is a command runner, Justfile is very similar to Makefile, but simpler.

# Use Bash for shell commands.
set shell := ["bash", "-e", "-u", "-o", "pipefail", "-c"]

############################################################################
#
#  Common commands(suitable for all machines)
#
############################################################################

# List all the just commands
default:
    @just --list

# Run eval tests
[group('nix')]
test:
    # TODO: Figure out how to make arm64 linux work too when flake checking and etc for future
    nix flake check --no-write-lock-file

# Evaluate a NixOS host configuration without building it.
[group('nix')]
eval-host host:
    nix eval ".#nixosConfigurations.{{ host }}.config.system.build.toplevel.drvPath" --raw --show-trace

[group('nix')]
eval what=".#hydraJobs":
    nix eval "{{ what }}" --raw --show-trace

# Interactive Rust TUI operator console (nick); available from `nix develop` or `nix run`.
[group('nick')]
nick *args:
    nix run .#nick --accept-flake-config -- {{ args }}

# List configured NixOS hosts discovered from modules/flake/hosts.nix
[group('nick')]
nick-hosts:
    nix run .#nick --accept-flake-config -- hosts

# Run a named command from built-ins or nick.toml (pass --host <host> or --yes as needed)
[group('nick')]
nick-run id *args:
    nix run .#nick --accept-flake-config -- run {{ id }} {{ args }}

# Print a configured Markdown guide
[group('nick')]
nick-guide topic="operations":
    nix run .#nick --accept-flake-config -- guide {{ topic }}

# Run read-only repository and environment health checks
[group('nick')]
nick-doctor:
    nix run .#nick --accept-flake-config -- doctor

# Write a starter nick.toml config file (pass --force to overwrite)
[group('nick')]
nick-init *args:
    nix run .#nick --accept-flake-config -- config-init {{ args }}

# Build a NixOS host system closure without changing the current system.
[group('nix')]
build-host host:
    nix build ".#nixosConfigurations.{{ host }}.config.system.build.toplevel" --no-link --print-build-logs

[group('nix')]
build what=".#hydraJobs" *args:
    NIX_CONFIG="accept-flake-config = true" \
    nix run --inputs-from . nixpkgs#nix-fast-build -- \
        --flake {{ what }} \
        --no-nom \
        --no-fold \
        --fail-fast \
        --skip-cached \
        {{ args }}

[group('nix')]
build-push cache="ell-nixos-config" what=".#hydraJobs" *args:
    NIX_CONFIG="accept-flake-config = true" \
    nix run --inputs-from . nixpkgs#nix-fast-build -- \
        --flake {{ what }} \
        --no-nom \
        --no-fold \
        --fail-fast \
        --skip-cached \
        --cachix-cache {{ cache }} \
        {{ args }}

# Update all the flake inputs
[group('nix')]
up:
    tack update

# Update specific input
# Usage: just upp nixpkgs
[group('nix')]
upp input:
    tack update {{ input }}

# List all generations of the system profile
[group('nix')]
history:
    nix profile history --profile /nix/var/nix/profiles/system

# Open a nix repl with nixpkgs from the flake registry
[group('nix')]
repl:
    nix repl -f flake:nixpkgs

# remove all old generations
# on darwin, you may need to switch to root user to run this command
[group('nix')]
clean:
    # Wipe out NixOS's history
    sudo nix profile wipe-history --profile /nix/var/nix/profiles/system
    # Wipe out home-manager's history
    nix profile wipe-history --profile "${XDG_STATE_HOME:-$HOME/.local/state}/nix/profiles/home-manager"

# Garbage collect all unused nix store entries
[group('nix')]
gc:
    # garbage collect all unused nix store entries(system-wide)
    sudo nix-collect-garbage --delete-older-than 7d
    # garbage collect all unused nix store entries(for the user - home-manager)
    # https://github.com/NixOS/nix/issues/8508
    nix-collect-garbage --delete-older-than 7d

[group('nix')]
fmt:
    # format the nix files in this repo
    nix fmt

# Show all the auto gc roots in the nix store
[group('nix')]
gcroot:
    ls -al /nix/var/nix/gcroots/auto/

# Verify all the store entries
# Nix Store can contains corrupted entries if the nix store object has been modified unexpectedly.
# This command will verify all the store entries,
# and we need to fix the corrupted entries manually via `sudo nix store delete <store-path-1> <store-path-2> ...`
[group('nix')]
verify-store:
    nix store verify --all

# Repair Nix Store Objects
[group('nix')]
repair-store *paths:
    nix store repair {{ paths }}

# override nixpkgs's commit hash
[group('nix')]
override-pkgs hash:
    tack update nixpkgs github:NixOS/nixpkgs/{{ hash }}

# =================================================
#
# Other useful commands
#
# =================================================

[group('common')]
path:
    printf '%s\n' "$PATH" | tr ':' '\n'

[group('common')]
trace-access app *args:
    strace -f -t -e trace=file {{ app }} {{ args }} 2>&1 >/dev/null \
        | grep -vE '(/nix/store|/newroot|/proc)' \
        | grep -oE '"/[^"]+"' \
        | tr -d '"' \
        | sort -u

[group('common')]
[linux]
penvof pid:
    sudo cat "/proc/{{ pid }}/environ" | tr '\0' '\n'

# Abandon old operations and garbage-collect unreachable objects
[group('jj')]
jgc:
    jj op abandon ..@-
    jj util gc --expire=now

# Advance the closest bookmark (e.g., main) to @- and push
[group('jj')]
jpush:
    jj bookmark move --from 'closest_bookmark(@-)' --to @-
    jj git push

# Fetch remote changes and rebase your current stack onto trunk
[group('jj')]
jsync:
    jj git fetch
    jj rebase -d 'trunk()'

# Show only your unpushed work on top of trunk
[group('jj')]
jlog:
    jj log -r 'trunk()..@'

[group('services')]
[linux]
list-inactive:
    systemctl list-units -all --state=inactive

[group('services')]
[linux]
list-failed:
    systemctl list-units -all --state=failed

[group('services')]
[linux]
list-systemd:
    systemctl list-units systemd-*

# =================================================
#
# GitHub CLI
#
# =================================================

[group('github')]
gh-login:
    gh auth login -h github.com --skip-ssh-key --git-protocol ssh
