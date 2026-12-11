#!/usr/bin/env bash
set -euo pipefail

program_name="nix-toolkit"

usage() {
  cat <<'EOF'
Usage:
  nix-toolkit [--help]
  nix-toolkit menu
  nix-toolkit hosts
  nix-toolkit rebuild [--host HOST] [--action evaluate|build|switch]
  nix-toolkit maintenance [test|flake-check|format|history|inputs|verify-store|gc|clean-generations|update-inputs]
  nix-toolkit guide [operations|install|recovery|secrets|architecture|module-example]
  nix-toolkit status

Interactive commands require a terminal. Without one, provide the host/action,
read-only maintenance task, or guide topic explicitly. Activation and
mutating maintenance tasks always require interactive Gum confirmation.

The install guide is documentation only. This tool never runs Disko,
partitioning, formatting, nixos-install, or secret-management commands.
EOF
}

die() {
  printf '%s: %s\n' "$program_name" "$*" >&2
  exit 2
}

has_tty() {
  [[ -t 0 && -t 2 ]]
}

has_stdout_tty() {
  [[ -t 0 && -t 1 ]]
}

require_tty() {
  if ! has_tty; then
    die "$1 requires a terminal; use --help for explicit non-interactive usage"
  fi
}

repository_root() {
  local root
  if ! root="$(git rev-parse --show-toplevel)"; then
    die "run this command from inside a nix-config checkout"
  fi
  if [[ ! -f "$root/flake.nix" || ! -f "$root/justfile" ]]; then
    die "the current Git checkout does not contain this flake and justfile"
  fi
  printf '%s\n' "$root"
}

read_hosts_json() {
  local hosts_json status
  if hosts_json="$(nix eval --json --apply builtins.attrNames .#nixosConfigurations)"; then
    :
  else
    status=$?
    printf '%s: could not read nixosConfigurations from this flake\n' "$program_name" >&2
    return "$status"
  fi
  if ! jq -e 'type == "array" and all(.[]; type == "string")' <<<"$hosts_json" >/dev/null; then
    printf '%s: flake returned an invalid host list\n' "$program_name" >&2
    return 1
  fi
  printf '%s\n' "$hosts_json"
}

host_description() {
  local host="$1" host_json status
  if host_json="$(nix eval --json ".#nixosConfigurations.${host}.config.dendrix")"; then
    :
  else
    status=$?
    printf '%s: could not read configuration details for host %s\n' "$program_name" "$host" >&2
    return "$status"
  fi
  jq -er '
    if .isWSL then
      "WSL; assumes an already-provisioned distribution; no Disko workflow"
    elif .hostname == "umbreon" then
      "AORUS hardware laptop; Umbreon Disko provisioning is manual"
    elif .hasImpermanence then
      "non-WSL host with impermanence; installation is not automated"
    else
      "non-WSL host; no installation workflow is provided"
    end
  ' <<<"$host_json"
}

list_hosts() {
  local hosts_json host description status
  hosts_json="$(read_hosts_json)"
  printf 'Configured NixOS outputs:\n'
  while IFS= read -r host; do
    if description="$(host_description "$host")"; then
      :
    else
      status=$?
      return "$status"
    fi
    printf '  %s -- %s\n' "$host" "$description"
  done < <(jq -r '.[]' <<<"$hosts_json")
}

select_host() {
  local requested="${1:-}" hosts_json host_list host
  hosts_json="$(read_hosts_json)"
  host_list="$(jq -r '.[]' <<<"$hosts_json")"
  if [[ -n "$requested" ]]; then
    if [[ ! "$requested" =~ ^[a-zA-Z0-9_-]+$ ]]; then
      printf '%s: invalid host name: %s\n' "$program_name" "$requested" >&2
      return 2
    fi
    if ! jq -e --arg host "$requested" 'index($host) != null' <<<"$hosts_json" >/dev/null; then
      printf '%s: %s is not a configured NixOS output; available hosts: %s\n' \
        "$program_name" "$requested" "$(tr '\n' ' ' <<<"$host_list")" >&2
      return 2
    fi
    printf '%s\n' "$requested"
    return
  fi
  require_tty "host selection"
  host="$(printf '%s\n' "$host_list" | gum choose --header 'Choose a configured NixOS host')"
  if [[ -z "$host" ]]; then
    die "no host was selected"
  fi
  printf '%s\n' "$host"
}

choose_rebuild_action() {
  local requested="${1:-}"
  if [[ -n "$requested" ]]; then
    case "$requested" in
      evaluate | build | switch) printf '%s\n' "$requested" ;;
      *) die "unknown rebuild action '$requested' (choose evaluate, build, or switch)" ;;
    esac
    return
  fi
  require_tty "rebuild action selection"
  case "$(printf '%s\n' \
    'Evaluate only' \
    'Build only' \
    'Switch (activate this system)' |
    gum choose --header 'Choose an operation')" in
    'Evaluate only') printf '%s\n' "evaluate" ;;
    'Build only') printf '%s\n' "build" ;;
    'Switch (activate this system)') printf '%s\n' "switch" ;;
    *) die "no rebuild action was selected" ;;
  esac
}

confirm_or_cancel() {
  local prompt="$1" status
  if gum confirm "$prompt"; then
    return 0
  else
    status=$?
  fi
  if (( status == 1 )); then
    printf 'Cancelled; no command was run.\n'
    return 1
  fi
  return "$status"
}

run_rebuild() {
  local host="$1" action="$2" command_text current_host status
  case "$action" in
    evaluate)
      command_text="just eval-host $host"
      printf 'Command: %s\n' "$command_text"
      just eval-host "$host"
      ;;
    build)
      command_text="just build-host $host"
      printf 'Command: %s\n' "$command_text"
      just build-host "$host"
      ;;
    switch)
      if [[ "$(uname -s)" != "Linux" ]] || ! command -v nixos-rebuild >/dev/null 2>&1; then
        die "activation requires a Linux system with nixos-rebuild available; evaluation and builds remain supported"
      fi
      command_text="sudo nixos-rebuild switch --flake .#$host"
      printf 'Command: %s\n' "$command_text" >&2
      current_host="$(hostname -s)"
      if [[ "$current_host" != "$host" ]]; then
        printf 'WARNING: %s differs from the running hostname %s.\n' "$host" "$current_host" >&2
        printf 'This command activates the selected flake configuration on this machine; it does not target a remote host.\n' >&2
        require_tty "cross-host activation"
        if confirm_or_cancel "Continue with this cross-host activation?"; then
          :
        else
          status=$?
          if (( status == 1 )); then
            return 0
          fi
          return "$status"
        fi
      fi
      require_tty "system activation"
      if confirm_or_cancel "Run exactly: $command_text ?"; then
        :
      else
        status=$?
        if (( status == 1 )); then
          return 0
        fi
        return "$status"
      fi
      sudo nixos-rebuild switch --flake ".#$host"
      ;;
  esac
}

rebuild() {
  local host="" action=""
  while (($#)); do
    case "$1" in
      --host)
        (($# >= 2)) || die "--host requires a host name"
        host="$2"
        shift 2
        ;;
      --action)
        (($# >= 2)) || die "--action requires evaluate, build, or switch"
        action="$2"
        shift 2
        ;;
      --help)
        usage
        return
        ;;
      *)
        die "unexpected rebuild argument '$1'"
        ;;
    esac
  done
  host="$(select_host "$host")"
  action="$(choose_rebuild_action "$action")"
  run_rebuild "$host" "$action"
}

maintenance_help() {
  cat <<'EOF'
Maintenance tasks:
  test              Run the existing just test evaluation.
  flake-check       Run nix flake check.
  format            Run just fmt (modifies files; confirmation required).
  history           Show system profile generations.
  inputs            Show locked input names and revisions.
  verify-store      Run just verify-store.
  gc                Run just gc (deletes store paths older than 7 days).
  clean-generations Run just clean (wipes system and user profile history).
  update-inputs     Run just up (updates and commits flake.lock).
EOF
}

run_maintenance() {
  local task="$1" command_text status metadata
  case "$task" in
    test)
      command_text="just test"
      printf 'Command: %s\n' "$command_text"
      just test
      ;;
    flake-check)
      command_text="nix flake check --show-trace"
      printf 'Command: %s\n' "$command_text"
      nix flake check --show-trace
      ;;
    format)
      command_text="just fmt"
      printf 'Command: %s (modifies repository files)\n' "$command_text" >&2
      require_tty "formatting confirmation"
      if confirm_or_cancel "Format this checkout with just fmt?"; then
        :
      else
        status=$?
        if (( status == 1 )); then return 0; fi
        return "$status"
      fi
      just fmt
      ;;
    history)
      command_text="just history"
      printf 'Command: %s\n' "$command_text"
      just history
      ;;
    inputs)
      printf 'Command: nix flake metadata --json (showing names and revisions only)\n'
      if metadata="$(nix flake metadata --json)"; then
        jq -r '
          .locks.nodes
          | to_entries
          | map(select(.key != "root"))
          | sort_by(.key)[]
          | [.key, (.value.locked.rev // "no revision")]
          | @tsv
        ' <<<"$metadata"
      else
        status=$?
        printf '%s: could not inspect flake metadata\n' "$program_name" >&2
        return "$status"
      fi
      ;;
    verify-store)
      command_text="just verify-store"
      printf 'Command: %s\n' "$command_text"
      just verify-store
      ;;
    gc)
      command_text="just gc"
      printf 'This invokes: sudo nix-collect-garbage --delete-older-than 7d\n' >&2
      printf '              nix-collect-garbage --delete-older-than 7d\n' >&2
      printf 'Command: %s (deletes eligible unused store paths)\n' "$command_text" >&2
      require_tty "garbage-collection confirmation"
      if confirm_or_cancel "Run both garbage-collection commands above?"; then
        :
      else
        status=$?
        if (( status == 1 )); then return 0; fi
        return "$status"
      fi
      just gc
      ;;
    clean-generations)
      command_text="just clean"
      printf 'This invokes: sudo nix profile wipe-history --profile /nix/var/nix/profiles/system\n' >&2
      printf "              nix profile wipe-history --profile \"\${XDG_STATE_HOME:-\$HOME/.local/state}/nix/profiles/home-manager\"\n" >&2
      printf 'Command: %s (removes profile history and rollback options)\n' "$command_text" >&2
      require_tty "generation-cleanup confirmation"
      if confirm_or_cancel "Wipe system and home-manager generation history?"; then
        :
      else
        status=$?
        if (( status == 1 )); then return 0; fi
        return "$status"
      fi
      just clean
      ;;
    update-inputs)
      command_text="just up"
      printf 'This invokes: nix flake update --commit-lock-file\n' >&2
      printf 'Command: %s (updates flake.lock and commits it)\n' "$command_text" >&2
      require_tty "input-update confirmation"
      if confirm_or_cancel "Update all locked flake inputs?"; then
        :
      else
        status=$?
        if (( status == 1 )); then return 0; fi
        return "$status"
      fi
      just up
      ;;
    help | --help)
      maintenance_help
      ;;
    *)
      die "unknown maintenance task '$task'; use 'nix-toolkit maintenance --help'"
      ;;
  esac
}

maintenance() {
  local task="${1:-}"
  if (($# > 1)); then
    die "maintenance accepts at most one task"
  fi
  if [[ -z "$task" ]]; then
    require_tty "maintenance task selection"
    task="$(printf '%s\n' \
      'test' \
      'flake-check' \
      'format' \
      'history' \
      'inputs' \
      'verify-store' \
      'gc' \
      'clean-generations' \
      'update-inputs' |
      gum choose --header 'Choose a maintenance task')"
  fi
  run_maintenance "$task"
}

guide() {
  local topic="${1:-}" doc
  if (($# > 1)); then
    die "guide accepts at most one topic"
  fi
  if [[ -z "$topic" ]]; then
    require_tty "guide selection"
    topic="$(printf '%s\n' \
      'operations' \
      'install' \
      'recovery' \
      'secrets' \
      'architecture' \
      'module-example' |
      gum choose --header 'Choose a guide (documentation only)')"
  fi
  case "$topic" in
    operations | recovery) doc="docs/operations.md" ;;
    install) doc="docs/disko.md" ;;
    secrets) doc="docs/secrets.md" ;;
    architecture) doc="docs/architecture.md" ;;
    module-example) doc="docs/module-example.md" ;;
    *) die "unknown guide '$topic'; choose operations, install, recovery, secrets, architecture, or module-example" ;;
  esac
  [[ -f "$doc" ]] || die "guide file not found: $doc"
  printf 'Documentation only: %s\n' "$doc"
  if has_stdout_tty; then
    gum pager <"$doc"
  else
    cat "$doc"
  fi
}

status() {
  printf 'Repository: %s\n' "$PWD"
  printf 'Running hostname: %s\n' "$(hostname -s)"
  printf '\nGit status:\n'
  git status --short --branch
  printf '\nTool versions:\n'
  nix --version
  just --version
  gum --version
}

menu() {
  require_tty "menu"
  case "$(printf '%s\n' \
    'Show configured hosts' \
    'Evaluate, build, or switch a host' \
    'Run checks and maintenance' \
    'Read installation and recovery guides' \
    'Show status' \
    'Quit' |
    gum choose --header 'nix-config toolkit')" in
    'Show configured hosts') list_hosts ;;
    'Evaluate, build, or switch a host') rebuild ;;
    'Run checks and maintenance') maintenance ;;
    'Read installation and recovery guides') guide ;;
    'Show status') status ;;
    'Quit') ;;
    *) die "no menu item was selected" ;;
  esac
}

main() {
  local command="${1:-menu}"
  if [[ "$command" == "--help" || "$command" == "-h" || "$command" == "help" ]]; then
    usage
    return
  fi
  shift || true
  local root
  root="$(repository_root)"
  cd "$root"
  case "$command" in
    menu) (($# == 0)) || die "menu accepts no arguments"; menu ;;
    hosts) (($# == 0)) || die "hosts accepts no arguments"; list_hosts ;;
    rebuild) rebuild "$@" ;;
    maintenance) maintenance "$@" ;;
    guide) guide "$@" ;;
    status) (($# == 0)) || die "status accepts no arguments"; status ;;
    *) die "unknown command '$command'; use --help" ;;
  esac
}

main "$@"
