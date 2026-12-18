#!/usr/bin/env bash
set -euo pipefail

toolkit="${1:?path to the toolkit script is required}"
test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT
stub_bin="$test_root/bin"
call_log="$test_root/calls"
output="$test_root/output"
mkdir -p "$stub_bin"
: >"$call_log"

write_stub() {
  local name="$1"
  printf '#!%s\n' "$BASH" >"$stub_bin/$name"
  cat >>"$stub_bin/$name"
  chmod +x "$stub_bin/$name"
}

write_stub git <<'STUB'
if [[ "$1" == "rev-parse" && "$2" == "--show-toplevel" ]]; then
  printf '%s\n' "$TEST_REPO"
elif [[ "$1" == "status" ]]; then
  printf '## test\n'
else
  printf 'unexpected git invocation: %s\n' "$*" >&2
  exit 90
fi
STUB

write_stub nix <<'STUB'
printf 'nix %s\n' "$*" >>"$CALL_LOG"
if [[ "${1:-}" == "--accept-flake-config" ]]; then
  shift
fi
if [[ "$1" == "eval" && "$*" == *"builtins.attrNames"* ]]; then
  printf '["umbreon","winpooter","fixture-impermanent","fixture-standard"]\n'
elif [[ "$1" == "eval" && "$*" == *"umbreon.config.dendrix"* ]]; then
  printf '{"hostname":"umbreon","isWSL":false,"hasImpermanence":true}\n'
elif [[ "$1" == "eval" && "$*" == *"winpooter.config.dendrix"* ]]; then
  printf '{"hostname":"winpooter","isWSL":true,"hasImpermanence":false}\n'
elif [[ "$1" == "eval" && "$*" == *"fixture-impermanent.config.dendrix"* ]]; then
  printf '{"hostname":"fixture-impermanent","isWSL":false,"hasImpermanence":true}\n'
elif [[ "$1" == "eval" && "$*" == *"fixture-standard.config.dendrix"* ]]; then
  printf '{"hostname":"fixture-standard","isWSL":false,"hasImpermanence":false}\n'
else
  printf 'unexpected nix invocation: %s\n' "$*" >&2
  exit 91
fi
STUB

write_stub just <<'STUB'
printf 'just %s\n' "$*" >>"$CALL_LOG"
STUB

write_stub gum <<'STUB'
case "$1" in
  choose)
    printf '%s\n' "${GUM_CHOICE:?GUM_CHOICE is required for a chooser test}"
    ;;
  confirm)
    printf 'gum confirm %s\n' "$*" >>"$CALL_LOG"
    [[ "${GUM_CONFIRM:-no}" == "yes" ]]
    ;;
  pager)
    cat
    ;;
  *)
    printf 'unexpected gum invocation: %s\n' "$*" >&2
    exit 92
    ;;
esac
STUB

write_stub leaf <<'STUB'
printf 'leaf %s\n' "$*" >>"$CALL_LOG"
cat "$1"
STUB

write_stub hostname <<'STUB'
printf '%s\n' "${RUNNING_HOST:-umbreon}"
STUB

write_stub uname <<'STUB'
printf 'Linux\n'
STUB

write_stub nixos-rebuild <<'STUB'
printf 'unexpected direct nixos-rebuild invocation\n' >&2
exit 93
STUB

write_stub sudo <<'STUB'
printf 'sudo %s\n' "$*" >>"$CALL_LOG"
STUB

export CALL_LOG="$call_log"
TEST_REPO="$test_root/repository"
mkdir -p "$TEST_REPO/docs"
touch "$TEST_REPO/flake.nix" "$TEST_REPO/justfile"
printf 'Fixture operations guide\n' >"$TEST_REPO/docs/operations.md"
export TEST_REPO
export PATH="$stub_bin:$PATH"

run_pty() {
  python3 - "$@" <<'PY'
import errno
import os
import pty
import sys

pid, terminal = pty.fork()
if pid == 0:
    os.execvp(sys.argv[1], sys.argv[1:])

output = bytearray()
while True:
    try:
        chunk = os.read(terminal, 4096)
    except OSError as error:
        if error.errno == errno.EIO:
            break
        raise
    if not chunk:
        break
    output.extend(chunk)
_, wait_status = os.waitpid(pid, 0)
sys.stdout.buffer.write(output)
exit_code = os.waitstatus_to_exitcode(wait_status)
if exit_code:
    sys.stderr.buffer.write(output)
sys.exit(exit_code)
PY
}

python3 "$toolkit" --help >"$output"
grep -q 'read-only maintenance task' "$output"

python3 "$toolkit" hosts >"$output"
grep -q 'umbreon -- AORUS hardware laptop; Umbreon Disko provisioning is manual' "$output"
grep -q 'winpooter -- WSL; assumes an already-provisioned distribution' "$output"
grep -q 'fixture-impermanent -- non-WSL host with impermanence; installation is not automated' "$output"
grep -q 'fixture-standard -- non-WSL host; no installation workflow is provided' "$output"

python3 "$toolkit" doctor >"$output"
grep -q 'nix-toolkit doctor' "$output"
grep -q 'flake.nix present' "$output"

: >"$call_log"
if python3 "$toolkit" guide operations >"$output"; then
  :
else
  printf 'explicit guide did not work without a TTY\n' >&2
  exit 1
fi
grep -q 'Fixture operations guide' "$output"
if grep -q '^leaf ' "$call_log"; then
  printf 'non-interactive guide unexpectedly invoked leaf\n' >&2
  exit 1
fi

if python3 "$toolkit" rebuild >"$output" 2>&1; then
  printf 'rebuild without a host unexpectedly succeeded without a TTY\n' >&2
  exit 1
fi
grep -q 'host selection requires a terminal' "$output"

: >"$call_log"
python3 "$toolkit" rebuild --host winpooter --action build >"$output"
grep -q '^Command: just build-host winpooter$' "$output"
grep -q '^just build-host winpooter$' "$call_log"

: >"$call_log"
if python3 "$toolkit" rebuild --host unknown --action build >"$output" 2>&1; then
  printf 'an unknown host unexpectedly succeeded\n' >&2
  exit 1
fi
if grep -q '^just ' "$call_log"; then
  printf 'an unknown host reached a just recipe\n' >&2
  exit 1
fi

: >"$call_log"
if python3 "$toolkit" rebuild --host umbreon --action switch >"$output" 2>&1; then
  printf 'switch unexpectedly succeeded without a TTY confirmation\n' >&2
  exit 1
fi
grep -q '^Command: sudo nixos-rebuild switch --flake .#umbreon$' "$output"
grep -q 'system activation requires a terminal' "$output"
if grep -q '^sudo ' "$call_log"; then
  printf 'switch reached sudo without an interactive confirmation\n' >&2
  exit 1
fi

: >"$call_log"
export GUM_CHOICE=winpooter GUM_CONFIRM=yes
run_pty python3 "$toolkit" rebuild --action build >"$output"
grep -q '^just build-host winpooter$' "$call_log"

: >"$call_log"
run_pty python3 "$toolkit" guide operations >"$output"
grep -q '^leaf docs/operations.md$' "$call_log"
grep -q 'Fixture operations guide' "$output"

: >"$call_log"
export GUM_CONFIRM=no
run_pty python3 "$toolkit" rebuild --host umbreon --action switch >"$output"
grep -q '^gum confirm confirm Run exactly:' "$call_log"
if grep -q '^sudo ' "$call_log"; then
  printf 'declined switch confirmation still reached sudo\n' >&2
  exit 1
fi

: >"$call_log"
export RUNNING_HOST=umbreon GUM_CONFIRM=yes
run_pty python3 "$toolkit" rebuild --host winpooter --action switch >"$output"
grep -q 'differs from the running hostname umbreon' "$output"
[[ "$(grep -c '^gum confirm ' "$call_log")" -eq 2 ]]
grep -q '^sudo nixos-rebuild switch --flake .#winpooter$' "$call_log"

printf 'nix-toolkit tests passed\n'
