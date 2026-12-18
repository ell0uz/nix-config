#!/usr/bin/env python3
"""AORUS 15P KC hardware GPU MUX switcher powered by Rich (with plain fallback)."""

from __future__ import annotations

import dataclasses
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

try:
    from rich import box
    from rich.console import Console
    from rich.panel import Panel
    from rich.table import Table
    from rich.text import Text

    HAS_RICH = True
except ImportError:
    HAS_RICH = False

ACPI_CALL = Path("/proc/acpi/call")
READ_CMD = r"\_SB.PCI0.AMW0.WMBC 0x00 0xE6 0x00"
WRITE_PREFIX = r"\_SB.PCI0.AMW0.WMBD 0x00 0xE6"

SELF_BIN = "@selfBin@"
MODPROBE_BIN = "@modprobe@"
LSPCI_BIN = "@lspci@"
SYSTEMCTL_BIN = "@systemctl@"
PKEXEC_BIN = "@pkexec@"

MODES = {
    "intel": ("0x00", "0x0", "Intel Graphics (MSHybrid)"),
    "nvidia": ("0x01", "0x1", "NVIDIA Graphics (dGPU-only)"),
}

# Catppuccin Macchiato palette
C_TEXT = "#cad3f5"
C_SUB = "#a5adcb"
C_BORDER = "#8aadf4"
C_ACCENT = "#c6a0f6"
C_OK = "#a6da95"
C_WARN = "#eed49f"
C_ERR = "#ed8796"
C_MUTED = "#6e738d"


class MuxError(Exception):
    def __init__(self, message: str, code: int = 1) -> None:
        super().__init__(message)
        self.code = code


@dataclasses.dataclass
class MuxState:
    booted_gpu: str
    cmos_hex: str
    pending_gpu: str
    pending_label: str
    reboot_required: bool

    def to_dict(self) -> dict[str, object]:
        return {
            "booted_gpu": self.booted_gpu,
            "cmos_hex": self.cmos_hex,
            "pending_gpu": self.pending_gpu,
            "pending_label": self.pending_label,
            "reboot_required": self.reboot_required,
        }


def make_console() -> Console | None:
    if not HAS_RICH or not sys.stdout.isatty():
        return None
    return Console()


def resolve_bin(injected: str, fallback_name: str) -> str | None:
    if injected.startswith("/") and os.path.exists(injected):
        return injected
    return shutil.which(fallback_name)


def ensure_root(argv: list[str]) -> None:
    if os.access(ACPI_CALL, os.W_OK) or os.geteuid() == 0:
        return
    target = SELF_BIN if SELF_BIN.startswith("/") else os.path.abspath(sys.argv[0])
    pkexec = resolve_bin(PKEXEC_BIN, "pkexec")
    if not pkexec:
        raise MuxError("Root privileges required, and pkexec is not available.")
    os.execv(pkexec, [pkexec, target, *argv])


def ensure_driver() -> None:
    if not ACPI_CALL.exists():
        modprobe = resolve_bin(MODPROBE_BIN, "modprobe")
        if modprobe:
            subprocess.run(
                [modprobe, "acpi_call"],
                check=False,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
    if not ACPI_CALL.exists():
        raise MuxError(
            f"{ACPI_CALL} is not available.\n"
            "Enable 'hardware.aorus-mux.enable = true;' in your NixOS config."
        )


def read_cmos_hex() -> str:
    try:
        ACPI_CALL.write_text(f"{READ_CMD}\n", encoding="utf-8")
        raw = ACPI_CALL.read_text(encoding="utf-8", errors="replace")
    except OSError as exc:
        raise MuxError(f"Failed to query {ACPI_CALL}: {exc}") from exc
    return raw.replace("\x00", "").replace("\n", "").replace(" ", "").strip()


def detect_booted_gpu() -> str:
    lspci = resolve_bin(LSPCI_BIN, "lspci")
    if not lspci:
        return "unknown"
    try:
        proc = subprocess.run(
            [lspci, "-d", "8086:", "-s", "00:02.0"],
            check=False,
            capture_output=True,
            text=True,
        )
    except OSError:
        return "unknown"
    return "intel" if "VGA" in proc.stdout else "nvidia"


def get_mux_state() -> MuxState:
    cmos = read_cmos_hex()
    booted = detect_booted_gpu()
    if cmos == "0x0":
        pending_gpu = "intel"
        pending_label = MODES["intel"][2]
    elif cmos == "0x1":
        pending_gpu = "nvidia"
        pending_label = MODES["nvidia"][2]
    else:
        pending_gpu = "unknown"
        pending_label = f"Unknown ({cmos or 'empty'})"
    reboot_required = (
        booted in ("intel", "nvidia")
        and pending_gpu in ("intel", "nvidia")
        and booted != pending_gpu
    )
    return MuxState(
        booted_gpu=booted,
        cmos_hex=cmos,
        pending_gpu=pending_gpu,
        pending_label=pending_label,
        reboot_required=reboot_required,
    )


def render_state_card(state: MuxState, console: Console | None) -> None:
    if console is None:
        print(
            f"Booted GPU: {state.booted_gpu} | CMOS (0x12): {state.cmos_hex} ({state.pending_label})"
        )
        if state.reboot_required:
            print("Note: Pending CMOS mode differs from booted GPU; reboot to apply.")
        return

    table = Table.grid(padding=(0, 2))
    table.add_column(style=f"bold {C_SUB}")
    table.add_column(style=C_TEXT)

    booted_color = (
        C_OK
        if state.booted_gpu == "intel"
        else C_ACCENT
        if state.booted_gpu == "nvidia"
        else C_MUTED
    )
    pending_color = (
        C_OK
        if state.pending_gpu == "intel"
        else C_ACCENT
        if state.pending_gpu == "nvidia"
        else C_WARN
    )

    table.add_row(
        "Booted Routing",
        Text(state.booted_gpu.upper(), style=f"bold {booted_color}"),
    )
    table.add_row(
        "Pending CMOS",
        Text(f"{state.pending_label} ({state.cmos_hex})", style=pending_color),
    )
    if state.reboot_required:
        table.add_row(
            "Status",
            Text(
                "Reboot pending (perform a reboot, not full power-off)",
                style=f"bold {C_WARN}",
            ),
        )
    else:
        table.add_row("Status", Text("Synced with booted GPU", style=C_OK))

    console.print(
        Panel(
            table,
            title=f"[bold {C_ACCENT}]AORUS 15P KC — Hardware GPU MUX[/]",
            border_style=C_BORDER,
            box=box.ROUNDED,
            padding=(1, 2),
        )
    )


def confirm_prompt(prompt: str) -> bool:
    try:
        answer = input(f"{prompt} [y/N]: ").strip().lower()
    except (EOFError, KeyboardInterrupt):
        return False
    return answer in ("y", "yes")


def reboot_now() -> None:
    systemctl = resolve_bin(SYSTEMCTL_BIN, "systemctl")
    if not systemctl:
        raise MuxError("systemctl not found; please reboot manually.")
    subprocess.run([systemctl, "reboot"], check=False)


def apply_mode(target_key: str, reboot_policy: str, console: Console | None) -> None:
    if target_key not in MODES:
        raise MuxError(f"Unsupported MUX mode: {target_key}", code=2)
    target_hex, expected_short, target_label = MODES[target_key]

    current = read_cmos_hex()
    if current == expected_short:
        msg = f"CMOS is already set to {target_label}. No write needed."
        if console:
            console.print(f"[{C_WARN}]●[/] {msg}")
        else:
            print(msg)
        return

    try:
        ACPI_CALL.write_text(f"{WRITE_PREFIX} {target_hex}\n", encoding="utf-8")
    except OSError as exc:
        raise MuxError(f"Failed to write {ACPI_CALL}: {exc}") from exc

    verified = read_cmos_hex()
    if verified != expected_short:
        raise MuxError(
            f"Verification mismatch: expected CMOS {expected_short}, read {verified!r}"
        )

    msg = f"CMOS updated to {target_label} (verified: {verified})"
    if console:
        console.print(f"[{C_OK}]✔[/] {msg}")
    else:
        print(msg)

    if reboot_policy == "yes":
        reboot_now()
    elif reboot_policy == "ask":
        if sys.stdin.isatty() and confirm_prompt(
            "Reboot now to apply the hardware MUX switch?"
        ):
            reboot_now()
        else:
            hint = "Remember to reboot (not full power-off) for the MUX change to take effect."
            if console:
                console.print(f"[{C_WARN}]![/] {hint}")
            else:
                print(hint)


def run_interactive(console: Console | None) -> None:
    state = get_mux_state()
    render_state_card(state, console)

    options = [
        ("nvidia", MODES["nvidia"][2]),
        ("intel", MODES["intel"][2]),
        ("exit", "Exit"),
    ]
    if console:
        console.print(f"\n[bold {C_SUB}]Select target GPU routing mode:[/]")
        for idx, (_, label) in enumerate(options, start=1):
            console.print(f"  [{C_ACCENT}]{idx}[/]) {label}")
    else:
        print("\nSelect target GPU routing mode:")
        for idx, (_, label) in enumerate(options, start=1):
            print(f"  {idx}) {label}")

    try:
        raw = input("Choice [1-3]: ").strip()
    except (EOFError, KeyboardInterrupt):
        return
    if raw not in ("1", "2"):
        return
    apply_mode(options[int(raw) - 1][0], "ask", console)


USAGE = """Usage: aorus-mux [COMMAND] [OPTIONS]

Commands:
  (no args)              Launch interactive GPU MUX switcher
  status [--json]        Show booted GPU & pending CMOS state
  nvidia | dgpu          Switch hardware MUX to NVIDIA Graphics (dGPU-only)
  intel  | hybrid        Switch hardware MUX to Intel Graphics (MSHybrid)

Options:
  --yes                  Reboot immediately after switching without prompting
  --no-reboot            Switch CMOS state without prompting to reboot
  --json                 Emit machine-readable JSON (status command)
  -h, --help             Show this help message
"""


def parse_reboot_policy(args: list[str]) -> str:
    if "--yes" in args or "yes" in args:
        return "yes"
    if "--no-reboot" in args or "no" in args:
        return "no"
    return "ask"


def dispatch(argv: list[str]) -> None:
    console = make_console()
    cmd = argv[0].lower() if argv else ""

    if cmd in ("-h", "--help", "help"):
        print(USAGE, end="")
        return

    if cmd == "status":
        as_json = "--json" in argv[1:]
        ensure_root(argv)
        ensure_driver()
        state = get_mux_state()
        if as_json:
            print(json.dumps(state.to_dict()))
        else:
            render_state_card(state, console)
        return

    if cmd in ("nvidia", "dgpu"):
        ensure_root(argv)
        ensure_driver()
        apply_mode("nvidia", parse_reboot_policy(argv[1:]), console)
        return

    if cmd in ("intel", "hybrid"):
        ensure_root(argv)
        ensure_driver()
        apply_mode("intel", parse_reboot_policy(argv[1:]), console)
        return

    if cmd == "":
        ensure_root(argv)
        ensure_driver()
        run_interactive(console)
        return

    raise MuxError(f"Unknown command: {argv[0]} (try --help)", code=2)


def main() -> int:
    try:
        dispatch(sys.argv[1:])
        return 0
    except MuxError as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return exc.code


if __name__ == "__main__":
    raise SystemExit(main())
