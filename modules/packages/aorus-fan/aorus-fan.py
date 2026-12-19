#!/usr/bin/env python3
"""AORUS laptop fan, thermal target, hwmon, curve, charging, and hotkey controller.

Replaces the legacy Bash script to eliminate shell sourcing of config/state files,
centralize strict integer/range validation, and elevate via scoped pkexec.
"""

from __future__ import annotations

import dataclasses
import datetime
import json
import os
import re
import select
import shutil
import subprocess
import sys
import tempfile
import termios
import time
import tty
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

# Catppuccin Macchiato palette
C_TEXT = "#cad3f5"
C_SUB = "#a5adcb"
C_BORDER = "#8aadf4"
C_ACCENT = "#c6a0f6"
C_OK = "#a6da95"
C_WARN = "#eed49f"
C_ERR = "#ed8796"
C_MUTED = "#6e738d"

SYSFS_DIR = Path("/sys/devices/platform/aorus_laptop")
HWMON_ROOT = Path("/sys/class/hwmon")
CONFIG_DIR = Path("/etc/aorus-fan")
CONFIG_FILE = CONFIG_DIR / "config.env"
STATE_DIR = Path("/run/aorus-fan")
PREV_STATE_FILE = STATE_DIR / "prev-state"

SELF_BIN = "@selfBin@"
MODPROBE_BIN = "@modprobe@"
PKEXEC_BIN = "@pkexec@"

MODE_NAMES = {
    0: "Normal",
    1: "Silent",
    2: "Gaming",
    3: "Custom",
    4: "Auto",
    5: "Fixed",
}

MODE_ALIASES = {
    "0": 0,
    "normal": 0,
    "1": 1,
    "silent": 1,
    "quiet": 1,
    "2": 2,
    "gaming": 2,
    "3": 3,
    "custom": 3,
    "4": 4,
    "auto": 4,
    "5": 5,
    "fixed": 5,
    "max": 5,
}

HWMON_ENABLE_LABELS = {
    "0": "Full 100%",
    "1": "Manual PWM",
    "2": "Auto BIOS",
}

KV_LINE_RE = re.compile(r"^([A-Z_][A-Z0-9_]*)=([0-9]+)$")


class CliError(Exception):
    """Expected user-facing error with an exit code."""

    def __init__(self, message: str, code: int = 1) -> None:
        super().__init__(message)
        self.code = code


@dataclasses.dataclass
class PolicyConfig:
    hotkey_mode: int = 5
    hotkey_custom_speed: int = 229
    quiet_thermal_target: int = 1


@dataclasses.dataclass
class SavedState:
    prev_mode: int = 0
    prev_custom_speed: int = 114
    prev_thermal_target: int = 0


def parse_kv_ints(path: Path) -> dict[str, int]:
    """Safely parse KEY=UINT lines without shell evaluation."""
    values: dict[str, int] = {}
    if not path.is_file() or path.is_symlink():
        return values
    try:
        raw_text = path.read_text(encoding="utf-8", errors="strict")
    except (OSError, UnicodeDecodeError):
        return values

    for raw_line in raw_text.splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        match = KV_LINE_RE.match(line)
        if not match:
            print(
                f"Warning: ignoring invalid line in {path}: {line!r}",
                file=sys.stderr,
            )
            continue
        values[match.group(1)] = int(match.group(2))
    return values


def atomic_write_kv(path: Path, pairs: dict[str, int], mode: int = 0o644) -> None:
    """Write validated KEY=INT entries atomically."""
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.is_symlink():
        raise CliError(f"Refusing to write through symlink: {path}")
    content = "".join(f"{key}={int(val)}\n" for key, val in pairs.items())
    fd, tmp_name = tempfile.mkstemp(dir=path.parent, prefix=f".{path.name}.")
    tmp_path = Path(tmp_name)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(content)
            handle.flush()
            os.fsync(handle.fileno())
        os.chmod(tmp_path, mode)
        os.replace(tmp_path, path)
    except Exception:
        tmp_path.unlink(missing_ok=True)
        raise


def validate_int_range(raw: str | int, minimum: int, maximum: int, label: str) -> int:
    text = str(raw).strip()
    if not text.isdigit():
        raise CliError(
            f"Invalid {label}: {raw!r} (must be integer between {minimum} and {maximum})",
            code=2,
        )
    value = int(text)
    if value < minimum or value > maximum:
        raise CliError(
            f"Invalid {label}: {value} (must be integer between {minimum} and {maximum})",
            code=2,
        )
    return value


def parse_mode(raw: str) -> int:
    mode = MODE_ALIASES.get(raw.strip().lower())
    if mode is None:
        raise CliError(
            f"Invalid fan mode: {raw} (expected 0-5 or normal|silent|gaming|custom|auto|fixed)",
            code=2,
        )
    return mode


def mode_name(mode: str | int) -> str:
    try:
        key = int(mode)
    except (TypeError, ValueError):
        return f"Unknown ({mode})"
    return MODE_NAMES.get(key, f"Unknown ({mode})")


def load_config() -> PolicyConfig:
    kv = parse_kv_ints(CONFIG_FILE)
    cfg = PolicyConfig()
    if "HOTKEY_MODE" in kv and 0 <= kv["HOTKEY_MODE"] <= 5:
        cfg.hotkey_mode = kv["HOTKEY_MODE"]
    if "HOTKEY_CUSTOM_SPEED" in kv and 0 <= kv["HOTKEY_CUSTOM_SPEED"] <= 229:
        cfg.hotkey_custom_speed = kv["HOTKEY_CUSTOM_SPEED"]
    if "QUIET_THERMAL_TARGET" in kv and kv["QUIET_THERMAL_TARGET"] in (0, 1):
        cfg.quiet_thermal_target = kv["QUIET_THERMAL_TARGET"]
    return cfg


def save_config(cfg: PolicyConfig) -> None:
    atomic_write_kv(
        CONFIG_FILE,
        {
            "HOTKEY_MODE": validate_int_range(cfg.hotkey_mode, 0, 5, "HOTKEY_MODE"),
            "HOTKEY_CUSTOM_SPEED": validate_int_range(
                cfg.hotkey_custom_speed, 0, 229, "HOTKEY_CUSTOM_SPEED"
            ),
            "QUIET_THERMAL_TARGET": validate_int_range(
                cfg.quiet_thermal_target, 0, 1, "QUIET_THERMAL_TARGET"
            ),
        },
        mode=0o644,
    )


def load_saved_state() -> SavedState | None:
    if not PREV_STATE_FILE.is_file() or PREV_STATE_FILE.is_symlink():
        return None
    kv = parse_kv_ints(PREV_STATE_FILE)
    state = SavedState()
    if "PREV_MODE" in kv and 0 <= kv["PREV_MODE"] <= 5:
        state.prev_mode = kv["PREV_MODE"]
    if "PREV_CUSTOM_SPEED" in kv and 0 <= kv["PREV_CUSTOM_SPEED"] <= 229:
        state.prev_custom_speed = kv["PREV_CUSTOM_SPEED"]
    if "PREV_THERMAL_TARGET" in kv and kv["PREV_THERMAL_TARGET"] in (0, 1):
        state.prev_thermal_target = kv["PREV_THERMAL_TARGET"]
    return state


def save_prev_state(state: SavedState) -> None:
    atomic_write_kv(
        PREV_STATE_FILE,
        {
            "PREV_MODE": validate_int_range(state.prev_mode, 0, 5, "PREV_MODE"),
            "PREV_CUSTOM_SPEED": validate_int_range(
                state.prev_custom_speed, 0, 229, "PREV_CUSTOM_SPEED"
            ),
            "PREV_THERMAL_TARGET": validate_int_range(
                state.prev_thermal_target, 0, 1, "PREV_THERMAL_TARGET"
            ),
        },
        mode=0o644,
    )


def can_write_sysfs() -> bool:
    return os.access(SYSFS_DIR / "fan_mode", os.W_OK)


def ensure_root(argv: list[str]) -> None:
    if can_write_sysfs() or os.geteuid() == 0:
        return
    target = SELF_BIN if SELF_BIN.startswith("/") else os.path.abspath(sys.argv[0])
    pkexec = PKEXEC_BIN if PKEXEC_BIN.startswith("/") else shutil.which("pkexec")
    if not pkexec or not os.path.exists(pkexec):
        raise CliError("Root privileges required, and pkexec is not available.")
    os.execv(pkexec, [pkexec, target, *argv])


def ensure_driver() -> None:
    if not SYSFS_DIR.is_dir():
        modprobe = (
            MODPROBE_BIN if MODPROBE_BIN.startswith("/") else shutil.which("modprobe")
        )
        if modprobe:
            subprocess.run(
                [modprobe, "aorus-laptop"],
                check=False,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
    if not SYSFS_DIR.is_dir():
        raise CliError(
            f"Error: {SYSFS_DIR} is not available.\n"
            "Enable 'hardware.aorus-fan.enable = true;' in your NixOS config."
        )


def read_fast(path: Path) -> str:
    try:
        val = (
            path.read_text(encoding="utf-8", errors="replace").replace("\r", "").strip()
        )
    except OSError:
        return "N/A"
    return val if val else "N/A"


def write_sysfs(path: Path, value: str | int) -> None:
    if not os.access(path, os.W_OK):
        raise CliError(f"Error: {path} is not writable.")
    try:
        path.write_text(str(value), encoding="utf-8")
    except OSError as exc:
        raise CliError(f"Error writing {path}: {exc}") from exc


def find_hwmon_dir() -> Path | None:
    if not HWMON_ROOT.is_dir():
        return None
    for candidate in sorted(HWMON_ROOT.glob("hwmon*")):
        if read_fast(candidate / "name") == "aorus_laptop":
            return candidate
    return None


def format_temp_mc(raw: str) -> str:
    try:
        val = int(raw)
    except ValueError:
        return raw
    whole = int(val / 1000)
    frac = (abs(val) % 1000) // 100
    return f"{whole}.{frac}°C"


def render_pwm_bar(raw: str, maximum: int) -> str:
    if not raw.isdigit() or maximum <= 0:
        return "[░░░░░░░░░░] N/A"
    pct = min(100, (int(raw) * 100) // maximum)
    filled = pct // 10
    return f"[{'█' * filled}{'░' * (10 - filled)}] {pct:3d}%"


def decode_light_sensor(raw: str) -> str:
    parts = raw.split()
    if len(parts) == 4 and all(p.isdigit() for p in parts):
        nums = [int(p) for p in parts]
        val = (nums[3] << 16) | (nums[2] << 8) | nums[1]
        return f"{val} (header={nums[0]}, low={nums[1]}, med={nums[2]}, high={nums[3]})"
    return raw


def set_thermal_target(value: int) -> None:
    validated = validate_int_range(value, 0, 1, "nv_thermal_target")
    node = SYSFS_DIR / "nv_thermal_target"
    if node.exists():
        write_sysfs(node, validated)


def apply_fan_mode(
    cfg: PolicyConfig, target_mode: int, custom_speed: int | None = None
) -> None:
    validated_mode = validate_int_range(target_mode, 0, 5, "fan_mode")
    write_sysfs(SYSFS_DIR / "fan_mode", validated_mode)

    if custom_speed is not None and validated_mode in (4, 5):
        validated_speed = validate_int_range(custom_speed, 0, 229, "fan_custom_speed")
        write_sysfs(SYSFS_DIR / "fan_custom_speed", validated_speed)

    if cfg.quiet_thermal_target == 1:
        set_thermal_target(1 if validated_mode == 1 else 0)


def toggle_hotkey_profile(cfg: PolicyConfig) -> str:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    saved = load_saved_state()
    if saved is not None:
        write_sysfs(SYSFS_DIR / "fan_mode", saved.prev_mode)
        if saved.prev_mode in (4, 5):
            write_sysfs(SYSFS_DIR / "fan_custom_speed", saved.prev_custom_speed)
        if (SYSFS_DIR / "nv_thermal_target").exists():
            write_sysfs(SYSFS_DIR / "nv_thermal_target", saved.prev_thermal_target)
        PREV_STATE_FILE.unlink(missing_ok=True)
        return (
            f"Restored previous profile: {mode_name(saved.prev_mode)} "
            f"(mode={saved.prev_mode})"
        )

    cur_mode_raw = read_fast(SYSFS_DIR / "fan_mode")
    cur_speed_raw = read_fast(SYSFS_DIR / "fan_custom_speed")
    cur_thermal_raw = read_fast(SYSFS_DIR / "nv_thermal_target")
    cur_mode = (
        int(cur_mode_raw) if cur_mode_raw in {"0", "1", "2", "3", "4", "5"} else 0
    )
    cur_speed = int(cur_speed_raw) if cur_speed_raw.isdigit() else 114
    cur_speed = min(229, max(0, cur_speed))
    cur_thermal = int(cur_thermal_raw) if cur_thermal_raw in {"0", "1"} else 0

    save_prev_state(
        SavedState(
            prev_mode=cur_mode,
            prev_custom_speed=cur_speed,
            prev_thermal_target=cur_thermal,
        )
    )
    apply_fan_mode(cfg, cfg.hotkey_mode, cfg.hotkey_custom_speed)
    return (
        f"Hotkey active: switched to {mode_name(cfg.hotkey_mode)} "
        f"(mode={cfg.hotkey_mode}, speed={cfg.hotkey_custom_speed})"
    )


def make_console() -> Console | None:
    if not HAS_RICH or not sys.stdout.isatty():
        return None
    return Console()


def collect_status_dict(cfg: PolicyConfig) -> dict[str, object]:
    mode = read_fast(SYSFS_DIR / "fan_mode")
    speed = read_fast(SYSFS_DIR / "fan_custom_speed")
    thermal = read_fast(SYSFS_DIR / "nv_thermal_target")
    pwm = read_fast(SYSFS_DIR / "fan_pwm")
    charge_mode = read_fast(SYSFS_DIR / "charge_mode")
    charge_limit = read_fast(SYSFS_DIR / "charge_limit")
    gpu_boost = read_fast(SYSFS_DIR / "gpu_boost")
    cycle = read_fast(SYSFS_DIR / "battery_cycle")
    s3 = read_fast(SYSFS_DIR / "usb_charge_s3_toggle")
    s4 = read_fast(SYSFS_DIR / "usb_charge_s4_toggle")
    power_on = read_fast(SYSFS_DIR / "power_on_time")
    light = decode_light_sensor(read_fast(SYSFS_DIR / "light_sensor"))

    hwmon_dir = find_hwmon_dir()
    hwmon: dict[str, object] | None = None
    if hwmon_dir is not None:
        l1 = read_fast(hwmon_dir / "temp1_label")
        l2 = read_fast(hwmon_dir / "temp2_label")
        l3 = read_fast(hwmon_dir / "temp3_label")
        hwmon = {
            "device": hwmon_dir.name,
            "cpu_rpm": read_fast(hwmon_dir / "fan1_input"),
            "cpu_pwm": read_fast(hwmon_dir / "pwm1"),
            "cpu_mode": HWMON_ENABLE_LABELS.get(
                read_fast(hwmon_dir / "pwm1_enable"), "Unknown"
            ),
            "gpu_rpm": read_fast(hwmon_dir / "fan2_input"),
            "gpu_pwm": read_fast(hwmon_dir / "pwm2"),
            "gpu_mode": HWMON_ENABLE_LABELS.get(
                read_fast(hwmon_dir / "pwm2_enable"), "Unknown"
            ),
            "temps": {
                ("temp1" if l1 == "N/A" else l1): format_temp_mc(
                    read_fast(hwmon_dir / "temp1_input")
                ),
                ("temp2" if l2 == "N/A" else l2): format_temp_mc(
                    read_fast(hwmon_dir / "temp2_input")
                ),
                ("temp3" if l3 == "N/A" else l3): format_temp_mc(
                    read_fast(hwmon_dir / "temp3_input")
                ),
            },
        }

    return {
        "fan_mode": mode,
        "fan_mode_name": mode_name(mode),
        "custom_fan_speed": speed,
        "cpu_pwm_ec": pwm,
        "thermal_target": thermal,
        "charge_mode": charge_mode,
        "charge_limit": charge_limit,
        "gpu_boost": gpu_boost,
        "battery_cycles": cycle,
        "usb_charge_s3": s3,
        "usb_charge_s4": s4,
        "power_on_time": power_on,
        "light_sensor": light,
        "hwmon": hwmon,
        "policy": {
            "hotkey_mode": cfg.hotkey_mode,
            "hotkey_mode_name": mode_name(cfg.hotkey_mode),
            "hotkey_custom_speed": cfg.hotkey_custom_speed,
            "quiet_thermal_target": cfg.quiet_thermal_target,
            "toggle_active": PREV_STATE_FILE.exists(),
        },
    }


def print_curve_table() -> None:
    idx_node = SYSFS_DIR / "fan_curve_index"
    data_node = SYSFS_DIR / "fan_curve_data"
    if not os.access(idx_node, os.W_OK) or not os.access(data_node, os.R_OK):
        return
    orig_idx = read_fast(idx_node)
    rows: list[tuple[int, int, int, str]] = []
    try:
        for i in range(15):
            write_sysfs(idx_node, i)
            raw = read_fast(data_node)
            if raw.isdigit():
                val = int(raw)
                temp = val & 255
                spd = (val >> 8) & 255
                rows.append((i, temp, spd, render_pwm_bar(str(spd), 255)))
    finally:
        if orig_idx.isdigit():
            try:
                write_sysfs(idx_node, orig_idx)
            except CliError:
                pass

    console = make_console()
    if console is None:
        print("Current Fan Curve Points (0-14):")
        print(f"  {'Index':<5} | {'Temp':<7} | {'Speed/255':<11} | Duty")
        print("  ------+---------+-------------+----------------")
        for i, temp, spd, bar in rows:
            print(f"  {i:<5d} | {temp:5d}°C | {spd:5d} / 255 | {bar}")
        return

    table = Table(
        title=f"[bold {C_ACCENT}]AORUS Fan Curve Points (0–14)[/]",
        box=box.ROUNDED,
        border_style=C_BORDER,
        header_style=f"bold {C_SUB}",
    )
    table.add_column("Index", justify="right", style=C_MUTED)
    table.add_column("Temp", justify="right", style=C_WARN)
    table.add_column("Speed / 255", justify="right", style=C_TEXT)
    table.add_column("Duty", style=C_OK)
    for i, temp, spd, bar in rows:
        table.add_row(str(i), f"{temp}°C", f"{spd} / 255", bar)
    console.print(table)


def print_status(cfg: PolicyConfig, *, as_json: bool = False) -> None:
    data = collect_status_dict(cfg)
    if as_json:
        print(json.dumps(data))
        return

    hwmon = data["hwmon"]
    policy = data["policy"]
    assert isinstance(policy, dict)
    thermal_label = "~55C Active" if data["thermal_target"] == "1" else "Disabled"
    charge_label = "Custom" if data["charge_mode"] == "1" else "Normal"
    quiet_label = (
        "Auto-enable in Silent & auto-disable outside"
        if cfg.quiet_thermal_target == 1
        else "Manual"
    )
    toggle_state = (
        "Active (saved previous state)" if policy["toggle_active"] else "Inactive"
    )

    console = make_console()
    if console is not None:
        grid = Table.grid(padding=(0, 2))
        grid.add_column(style=f"bold {C_SUB}")
        grid.add_column(style=C_TEXT)
        grid.add_row("Fan Mode", f"{data['fan_mode_name']} [{data['fan_mode']}]")
        grid.add_row("Custom Speed", f"{data['custom_fan_speed']} / 229")
        grid.add_row("EC CPU PWM", f"{data['cpu_pwm_ec']} / 229")
        if isinstance(hwmon, dict):
            grid.add_row(
                f"CPU Fan ({hwmon['device']})",
                f"{hwmon['cpu_rpm']} RPM (pwm1={hwmon['cpu_pwm']}/255, {hwmon['cpu_mode']})",
            )
            grid.add_row(
                f"GPU Fan ({hwmon['device']})",
                f"{hwmon['gpu_rpm']} RPM (pwm2={hwmon['gpu_pwm']}/255, {hwmon['gpu_mode']})",
            )
            temps = hwmon["temps"]
            assert isinstance(temps, dict)
            grid.add_row(
                "HWMON Temps", " · ".join(f"{k}={v}" for k, v in temps.items())
            )
        else:
            grid.add_row("HWMON", Text("not found", style=C_MUTED))
        grid.add_row("Thermal Target", f"{data['thermal_target']} ({thermal_label})")
        grid.add_row("Charging", f"{charge_label} ({data['charge_limit']}%)")
        grid.add_row("GPU Boost", str(data["gpu_boost"]))
        grid.add_row("Battery Cycles", str(data["battery_cycles"]))
        grid.add_row(
            "USB Charge S3/S4", f"{data['usb_charge_s3']} / {data['usb_charge_s4']}"
        )
        grid.add_row("Power On Time", str(data["power_on_time"]))
        grid.add_row("Light Sensor", str(data["light_sensor"]))
        grid.add_row(
            "KEY_PROG2 Target",
            f"{policy['hotkey_mode_name']} [{policy['hotkey_mode']}] (speed {policy['hotkey_custom_speed']})",
        )
        grid.add_row("Quiet ~55C Policy", quiet_label)
        grid.add_row("Hotkey Toggle", toggle_state)

        console.print(
            Panel(
                grid,
                title=f"[bold {C_ACCENT}]AORUS Laptop EC Status[/]",
                subtitle=f"[{C_MUTED}]{SYSFS_DIR}[/]",
                border_style=C_BORDER,
                box=box.ROUNDED,
                padding=(1, 2),
            )
        )
        return

    if isinstance(hwmon, dict):
        temps = hwmon["temps"]
        assert isinstance(temps, dict)
        temp_str = " · ".join(f"{k}={v}" for k, v in temps.items())
        hwmon_block = (
            f"  HWMON ({hwmon['device']})   : CPU {hwmon['cpu_rpm']} RPM (pwm1={hwmon['cpu_pwm']}/255, {hwmon['cpu_mode']})\n"
            f"                       GPU {hwmon['gpu_rpm']} RPM (pwm2={hwmon['gpu_pwm']}/255, {hwmon['gpu_mode']})\n"
            f"  HWMON Temps        : {temp_str}"
        )
    else:
        hwmon_block = "  HWMON Interface    : not found"

    print(
        f"AORUS Laptop EC Status ({SYSFS_DIR})\n"
        f"  Fan Mode           : {data['fan_mode_name']} [{data['fan_mode']}]\n"
        f"  Custom Fan Speed   : {data['custom_fan_speed']} / 229\n"
        f"  CPU Fan PWM (EC)   : {data['cpu_pwm_ec']} / 229\n"
        f"{hwmon_block}\n"
        f"  Thermal Target     : {data['thermal_target']} ({thermal_label})\n"
        f"  Charging Mode      : {data['charge_mode']} ({charge_label})\n"
        f"  Charging Limit     : {data['charge_limit']}%\n"
        f"  GPU Boost          : {data['gpu_boost']}\n"
        f"  Battery Cycles     : {data['battery_cycles']}\n"
        f"  USB Charge S3 / S4 : {data['usb_charge_s3']} / {data['usb_charge_s4']}\n"
        f"  Power On Time      : {data['power_on_time']}\n"
        f"  Light Sensor       : {data['light_sensor']}\n"
        "Hotkey Policy (KEY_PROG2 / XF86Launch2):\n"
        f"  Target Profile     : {policy['hotkey_mode_name']} [{policy['hotkey_mode']}] "
        f"(custom speed: {policy['hotkey_custom_speed']})\n"
        f"  Quiet ~55C Policy  : {quiet_label}\n"
        f"  Hotkey Toggle State: {toggle_state}"
    )


def _color_temp(temp: str) -> str:
    head = temp.split(".", 1)[0]
    try:
        num = int(head)
    except ValueError:
        return f"\033[38;5;242m{temp}\033[0m"
    if num >= 80:
        return f"\033[38;5;196m{temp}\033[0m"
    if num >= 65:
        return f"\033[38;5;214m{temp}\033[0m"
    return f"\033[38;5;82m{temp}\033[0m"


def run_monitor(interval_raw: str = "1") -> None:
    try:
        interval = float(interval_raw)
    except ValueError as exc:
        raise CliError(f"Invalid monitor interval: {interval_raw}", code=2) from exc
    if interval <= 0:
        raise CliError(f"Invalid monitor interval: {interval_raw}", code=2)

    hwmon_dir = find_hwmon_dir()
    can_write = can_write_sysfs()
    use_alt = sys.stdout.isatty()
    interactive_stdin = sys.stdin.isatty()
    old_tty_attrs = None
    status_msg = ""

    if use_alt:
        sys.stdout.write("\033[?1049h\033[?25l")
        sys.stdout.flush()
    if interactive_stdin:
        old_tty_attrs = termios.tcgetattr(sys.stdin.fileno())
        tty.setcbreak(sys.stdin.fileno())

    try:
        while True:
            cfg = load_config()
            now = datetime.datetime.now().strftime("%H:%M:%S")
            mode = read_fast(SYSFS_DIR / "fan_mode")
            speed = read_fast(SYSFS_DIR / "fan_custom_speed")
            pwm = read_fast(SYSFS_DIR / "fan_pwm")
            thermal = read_fast(SYSFS_DIR / "nv_thermal_target")
            charge_mode = read_fast(SYSFS_DIR / "charge_mode")
            charge_limit = read_fast(SYSFS_DIR / "charge_limit")
            gpu_boost = read_fast(SYSFS_DIR / "gpu_boost")
            cycle = read_fast(SYSFS_DIR / "battery_cycle")

            if hwmon_dir is None or not hwmon_dir.is_dir():
                hwmon_dir = find_hwmon_dir()
            if hwmon_dir is not None:
                p1 = read_fast(hwmon_dir / "pwm1")
                p1e = HWMON_ENABLE_LABELS.get(
                    read_fast(hwmon_dir / "pwm1_enable"), "Unknown"
                )
                f1 = read_fast(hwmon_dir / "fan1_input")
                p2 = read_fast(hwmon_dir / "pwm2")
                p2e = HWMON_ENABLE_LABELS.get(
                    read_fast(hwmon_dir / "pwm2_enable"), "Unknown"
                )
                f2 = read_fast(hwmon_dir / "fan2_input")
                l1 = read_fast(hwmon_dir / "temp1_label")
                l1 = "temp1" if l1 == "N/A" else l1
                l2 = read_fast(hwmon_dir / "temp2_label")
                l2 = "temp2" if l2 == "N/A" else l2
                l3 = read_fast(hwmon_dir / "temp3_label")
                l3 = "temp3" if l3 == "N/A" else l3
                t1 = _color_temp(format_temp_mc(read_fast(hwmon_dir / "temp1_input")))
                t2 = _color_temp(format_temp_mc(read_fast(hwmon_dir / "temp2_input")))
                t3 = _color_temp(format_temp_mc(read_fast(hwmon_dir / "temp3_input")))
                bar1 = render_pwm_bar(p1, 255)
                bar2 = render_pwm_bar(p2, 255)
            else:
                p1 = p1e = f1 = p2 = p2e = f2 = "N/A"
                l1, l2, l3 = "temp1", "temp2", "temp3"
                t1 = t2 = t3 = "N/A"
                bar1 = bar2 = "[░░░░░░░░░░] N/A"

            if use_alt:
                cols = shutil.get_terminal_size((82, 24)).columns
                box_w = max(54, min(82, cols))
                h_bar = "─" * (box_w - 2)
                c_bdr = "\033[38;5;111m"
                c_title = "\033[1;38;5;212m"
                c_lbl = "\033[38;5;246m"
                c_val = "\033[1;38;5;255m"
                c_ok = "\033[38;5;82m"
                c_warn = "\033[38;5;214m"
                c_dim = "\033[38;5;242m"
                c_rst = "\033[0m"
                rcol = f"\033[{box_w}G"

                toggle_str = (
                    f"{c_ok}Active{c_rst} {c_dim}(KEY_PROG2){c_rst}"
                    if PREV_STATE_FILE.exists()
                    else f"{c_dim}Standby{c_rst}"
                )
                thermal_str = (
                    f"{c_ok}Enabled (~55C){c_rst}"
                    if thermal == "1"
                    else f"{c_dim}Disabled{c_rst}"
                )
                quiet_str = (
                    f"{c_ok}ON{c_rst}"
                    if cfg.quiet_thermal_target == 1
                    else f"{c_dim}OFF{c_rst}"
                )
                charge_str = (
                    f"{c_warn}Custom {charge_limit}%{c_rst}"
                    if charge_mode == "1"
                    else "Normal"
                )
                hint = (
                    "Keys: [0-5] Mode · [t] Toggle · [+/-] Speed · [r] Refresh · [q] Quit"
                    if can_write
                    else "Keys: [r] Refresh · [q] Quit (run with pkexec for live controls)"
                )

                lines = [
                    f"\033[H{c_bdr}╭{h_bar}╮{c_rst}",
                    f"{c_bdr}│{c_rst}  {c_title}AORUS Live Monitor{c_rst} {c_dim}({now} · {interval:g}s){c_rst}\033[K{rcol}{c_bdr}│{c_rst}",
                    f"{c_bdr}│{c_rst}  {c_lbl}Fan Mode      :{c_rst} {c_val}{mode_name(mode)} [{mode}]{c_rst} {c_dim}(custom={speed}/229, EC={pwm}/229){c_rst}\033[K{rcol}{c_bdr}│{c_rst}",
                    f"{c_bdr}│{c_rst}  {c_lbl}CPU Fan (pwm1):{c_rst} {c_val}{f1} RPM{c_rst} {bar1} {c_dim}({p1}/255 · {p1e}){c_rst}\033[K{rcol}{c_bdr}│{c_rst}",
                    f"{c_bdr}│{c_rst}  {c_lbl}GPU Fan (pwm2):{c_rst} {c_val}{f2} RPM{c_rst} {bar2} {c_dim}({p2}/255 · {p2e}){c_rst}\033[K{rcol}{c_bdr}│{c_rst}",
                    f"{c_bdr}│{c_rst}  {c_lbl}Temperatures  :{c_rst} {l1}={t1} · {l2}={t2} · {l3}={t3}\033[K{rcol}{c_bdr}│{c_rst}",
                    f"{c_bdr}│{c_rst}  {c_lbl}Thermal Limit :{c_rst} {thermal_str} · Quiet Auto: {quiet_str}\033[K{rcol}{c_bdr}│{c_rst}",
                    f"{c_bdr}│{c_rst}  {c_lbl}KEY_PROG2     :{c_rst} {toggle_str} -> {c_val}{mode_name(cfg.hotkey_mode)} [{cfg.hotkey_mode}]{c_rst} ({cfg.hotkey_custom_speed})\033[K{rcol}{c_bdr}│{c_rst}",
                    f"{c_bdr}│{c_rst}  {c_lbl}Power / GPU   :{c_rst} Charge {charge_str} · GPU Boost {c_val}{gpu_boost}{c_rst} · Cycles {cycle}\033[K{rcol}{c_bdr}│{c_rst}",
                    f"{c_bdr}╰{h_bar}╯{c_rst}",
                    f"{c_dim}{hint}{c_rst}",
                ]
                if status_msg:
                    lines.append(f"{c_ok}{status_msg}{c_rst}\033[J")
                else:
                    lines[-1] += "\033[J"
                sys.stdout.write("\n".join(lines))
                sys.stdout.flush()
            else:
                print(
                    f"[{now}] Mode: {mode_name(mode)} | CPU: {f1} RPM ({p1}) | "
                    f"GPU: {f2} RPM ({p2}) | {l1}={t1} {l2}={t2} {l3}={t3}",
                    flush=True,
                )

            if interactive_stdin:
                ready, _, _ = select.select([sys.stdin], [], [], interval)
                if ready:
                    key = sys.stdin.read(1)
                    if key in ("q", "Q"):
                        break
                    if key in ("r", "R"):
                        status_msg = f"Refreshed at {now}"
                    elif key in {"0", "1", "2", "3", "4", "5"} and can_write:
                        PREV_STATE_FILE.unlink(missing_ok=True)
                        apply_fan_mode(cfg, int(key))
                        status_msg = f"Switched fan mode to {mode_name(key)} [{key}]"
                    elif key in ("t", "T") and can_write:
                        status_msg = toggle_hotkey_profile(cfg)
                    elif key in ("+", "=", "-", "_") and can_write:
                        if mode in ("4", "5") and speed.isdigit():
                            delta = 10 if key in ("+", "=") else -10
                            new_speed = max(0, min(229, int(speed) + delta))
                            write_sysfs(SYSFS_DIR / "fan_custom_speed", new_speed)
                            status_msg = f"Updated custom speed to {new_speed}/229"
                        else:
                            status_msg = (
                                "Speed +/- only works in Auto (4) or Fixed (5) mode"
                            )
            else:
                time.sleep(interval)
    except KeyboardInterrupt:
        pass
    finally:
        if old_tty_attrs is not None:
            termios.tcsetattr(sys.stdin.fileno(), termios.TCSADRAIN, old_tty_attrs)
        if use_alt:
            sys.stdout.write("\033[?25h\033[?1049l")
            sys.stdout.flush()


def prompt_choice(header: str, options: list[str]) -> str | None:
    print(f"\n{header}")
    for idx, label in enumerate(options, start=1):
        print(f"  {idx}) {label}")
    while True:
        raw = input(f"Select [1-{len(options)}]: ").strip()
        if not raw:
            return None
        if raw.isdigit() and 1 <= int(raw) <= len(options):
            return options[int(raw) - 1]
        print("Invalid selection, try again.")


def prompt_int(header: str, default: int, minimum: int, maximum: int) -> int:
    while True:
        raw = input(f"{header} [{default}]: ").strip()
        candidate = str(default) if raw == "" else raw
        try:
            return validate_int_range(candidate, minimum, maximum, header)
        except CliError as exc:
            print(str(exc))


def prompt_confirm(prompt: str) -> bool:
    raw = input(f"{prompt} [y/N]: ").strip().lower()
    return raw in ("y", "yes")


def run_tui() -> None:
    while True:
        cfg = load_config()
        mode = read_fast(SYSFS_DIR / "fan_mode")
        pwm = read_fast(SYSFS_DIR / "fan_pwm")
        thermal = read_fast(SYSFS_DIR / "nv_thermal_target")
        charge_mode = read_fast(SYSFS_DIR / "charge_mode")
        charge_limit = read_fast(SYSFS_DIR / "charge_limit")
        cycle = read_fast(SYSFS_DIR / "battery_cycle")

        print(
            "\n┌────────────────────────────────────────────────────────────┐\n"
            "│ AORUS Laptop — Fan, Thermal & Power Control                │\n"
            f"│ Fan Mode      : {mode_name(mode)} [{mode}] (PWM: {pwm})\n"
            f"│ Thermal (~55C): {'Active (1)' if thermal == '1' else 'Off (0)'} · "
            f"Quiet Auto: {'ON' if cfg.quiet_thermal_target == 1 else 'OFF'}\n"
            f"│ Hotkey Target : {mode_name(cfg.hotkey_mode)} [{cfg.hotkey_mode}] "
            f"(Speed {cfg.hotkey_custom_speed})\n"
            f"│ Battery       : {'Custom ' + charge_limit + '%' if charge_mode == '1' else 'Normal'} "
            f"· Cycles: {cycle}\n"
            "└────────────────────────────────────────────────────────────┘"
        )

        action = prompt_choice(
            "Select operation:",
            [
                "Switch fan mode",
                "Toggle hotkey profile (KEY_PROG2)",
                "Set custom fan speed (0-229)",
                "Control HWMON CPU/GPU fans (pwm1/pwm2)",
                "Edit fan curve point (0-14)",
                "Configure hotkey & Quiet thermal target",
                "Charging mode & limit (60-100%)",
                "GPU boost level (0-3)",
                "Live hardware monitor",
                "Show all sensor nodes",
                "Exit",
            ],
        )
        if action is None or action == "Exit":
            break

        try:
            if action == "Switch fan mode":
                choice = prompt_choice(
                    "Select Fan Mode:",
                    [
                        "0 - Normal",
                        "1 - Silent (Quiet)",
                        "2 - Gaming",
                        "3 - Custom (Fan Curve)",
                        "4 - Auto (Custom Speed)",
                        "5 - Fixed (Custom Speed)",
                    ],
                )
                if choice:
                    target = int(choice.split(" - ", 1)[0])
                    PREV_STATE_FILE.unlink(missing_ok=True)
                    if target in (4, 5):
                        cur = read_fast(SYSFS_DIR / "fan_custom_speed")
                        default_spd = int(cur) if cur.isdigit() else 114
                        spd = prompt_int(
                            "Custom fan speed (0-229)", default_spd, 0, 229
                        )
                        apply_fan_mode(cfg, target, spd)
                    else:
                        apply_fan_mode(cfg, target)
                    print(
                        f"✔ Fan mode set to {mode_name(target)} "
                        f"(nv_thermal_target={read_fast(SYSFS_DIR / 'nv_thermal_target')})"
                    )
            elif action == "Toggle hotkey profile (KEY_PROG2)":
                print(f"✔ {toggle_hotkey_profile(cfg)}")
            elif action == "Set custom fan speed (0-229)":
                cur_mode = read_fast(SYSFS_DIR / "fan_mode")
                if cur_mode not in ("4", "5"):
                    if prompt_confirm(
                        "Custom speed only applies in Auto (4) or Fixed (5). Switch to Fixed (5)?"
                    ):
                        apply_fan_mode(cfg, 5)
                    else:
                        continue
                cur = read_fast(SYSFS_DIR / "fan_custom_speed")
                default_spd = int(cur) if cur.isdigit() else 114
                spd = prompt_int("Custom fan speed (0-229)", default_spd, 0, 229)
                write_sysfs(SYSFS_DIR / "fan_custom_speed", spd)
                print(f"✔ fan_custom_speed updated to {spd}/229")
            elif action == "Control HWMON CPU/GPU fans (pwm1/pwm2)":
                hwmon_dir = find_hwmon_dir()
                if hwmon_dir is None:
                    print("Error: aorus_laptop hwmon node not found.")
                    continue
                chan_choice = prompt_choice(
                    f"Select HWMON channel ({hwmon_dir}):",
                    ["pwm1 - CPU Fan", "pwm2 - GPU Fan"],
                )
                if not chan_choice:
                    continue
                channel = chan_choice.split(" - ", 1)[0]
                if not (hwmon_dir / channel).exists():
                    print(f"Error: {hwmon_dir / channel} is not exposed on this model.")
                    continue
                mode_choice = prompt_choice(
                    f"Select {channel} control mode:",
                    [
                        "0 - Full speed (100% duty)",
                        "1 - Manual PWM (0-255)",
                        "2 - Automatic BIOS fan curve",
                    ],
                )
                if not mode_choice:
                    continue
                mval = int(mode_choice.split(" - ", 1)[0])
                if mval == 1:
                    cur = read_fast(hwmon_dir / channel)
                    default_pwm = int(cur) if cur.isdigit() else 128
                    new_pwm = prompt_int(
                        f"{channel} duty cycle (0-255)", default_pwm, 0, 255
                    )
                    write_sysfs(hwmon_dir / channel, new_pwm)
                    print(f"✔ {channel} set to {new_pwm}/255")
                else:
                    write_sysfs(hwmon_dir / f"{channel}_enable", mval)
                    print(f"✔ {channel}_enable set to {mval}")
            elif action == "Edit fan curve point (0-14)":
                print_curve_table()
                idx = prompt_int("Fan curve index (0-14)", 0, 0, 14)
                temp = prompt_int("Temperature threshold °C (0-100)", 55, 0, 100)
                spd = prompt_int("Fan speed value (0-255)", 127, 0, 255)
                encoded = spd * 256 + temp
                write_sysfs(SYSFS_DIR / "fan_curve_index", idx)
                write_sysfs(SYSFS_DIR / "fan_curve_data", encoded)
                if prompt_confirm(
                    "Switch to Custom fan mode (3) so the curve takes effect?"
                ):
                    PREV_STATE_FILE.unlink(missing_ok=True)
                    apply_fan_mode(cfg, 3)
                print(
                    f"✔ Curve index {idx} set to {temp}C -> speed {spd} (encoded {encoded})"
                )
            elif action == "Configure hotkey & Quiet thermal target":
                choice = prompt_choice(
                    "Configure Hotkey & Quiet Mode Policy:",
                    [
                        f"Set KEY_PROG2 target profile ({mode_name(cfg.hotkey_mode)} @ {cfg.hotkey_custom_speed})",
                        f"Toggle Quiet mode auto nv_thermal_target ({'Enabled' if cfg.quiet_thermal_target == 1 else 'Disabled'})",
                        f"Manual toggle nv_thermal_target now ({read_fast(SYSFS_DIR / 'nv_thermal_target')})",
                        "Back",
                    ],
                )
                if choice and choice.startswith("Set KEY_PROG2"):
                    mchoice = prompt_choice(
                        "Choose profile activated by KEY_PROG2:",
                        [
                            "5 - Fixed (Max / Custom Speed)",
                            "2 - Gaming",
                            "4 - Auto (Custom Speed)",
                            "3 - Custom (Fan Curve)",
                            "1 - Silent",
                            "0 - Normal",
                        ],
                    )
                    if mchoice:
                        new_mode = int(mchoice.split(" - ", 1)[0])
                        cfg.hotkey_mode = new_mode
                        if new_mode in (4, 5):
                            cfg.hotkey_custom_speed = prompt_int(
                                "Custom speed for hotkey profile (0-229)",
                                cfg.hotkey_custom_speed,
                                0,
                                229,
                            )
                        save_config(cfg)
                        print(
                            f"✔ Saved KEY_PROG2 target: {mode_name(cfg.hotkey_mode)} "
                            f"(speed {cfg.hotkey_custom_speed})"
                        )
                elif choice and choice.startswith("Toggle Quiet"):
                    cfg.quiet_thermal_target = 0 if cfg.quiet_thermal_target == 1 else 1
                    save_config(cfg)
                    print(
                        "✔ Quiet mode auto nv_thermal_target is now "
                        f"{'Enabled' if cfg.quiet_thermal_target == 1 else 'Disabled'}"
                    )
                elif choice and choice.startswith("Manual toggle"):
                    next_val = (
                        0 if read_fast(SYSFS_DIR / "nv_thermal_target") == "1" else 1
                    )
                    set_thermal_target(next_val)
                    print(f"✔ nv_thermal_target set to {next_val}")
            elif action == "Charging mode & limit (60-100%)":
                mchoice = prompt_choice(
                    "Select charging mode:",
                    ["0 - Normal (100%)", "1 - Custom (enforce charge limit)"],
                )
                if mchoice:
                    cmode = int(mchoice.split(" - ", 1)[0])
                    write_sysfs(SYSFS_DIR / "charge_mode", cmode)
                    if cmode == 1:
                        cur = read_fast(SYSFS_DIR / "charge_limit")
                        default_lim = int(cur) if cur.isdigit() else 80
                        limit = prompt_int(
                            "Charging limit percentage (60-100)", default_lim, 60, 100
                        )
                        write_sysfs(SYSFS_DIR / "charge_limit", limit)
                        print(f"✔ Charging set to Custom with {limit}% limit")
                    else:
                        print("✔ Charging set to Normal")
            elif action == "GPU boost level (0-3)":
                bchoice = prompt_choice("Select GPU boost mode:", ["0", "1", "2", "3"])
                if bchoice is not None:
                    write_sysfs(SYSFS_DIR / "gpu_boost", int(bchoice))
                    print(f"✔ gpu_boost set to {bchoice}")
            elif action == "Live hardware monitor":
                run_monitor("1")
            elif action == "Show all sensor nodes":
                print_status(cfg)
                input("\nPress Enter to return to menu...")
        except CliError as exc:
            print(f"Error: {exc}", file=sys.stderr)


USAGE = """Usage: aorus-fan [COMMAND]

Commands:
  (no args)                      Launch interactive control menu
  status                         Print all fan, thermal, hwmon, charge, and sensor nodes
  monitor [seconds]              Live interactive monitor (supports decimals like 0.5; default 1s)
  toggle                         Toggle between previous state and configured KEY_PROG2 profile
  mode <0..5|name> [speed]       Switch fan mode (normal|silent|gaming|custom|auto|fixed)
  speed <0..229>                 Set custom fan speed (effective in auto/fixed mode)
  hwmon <cpu|gpu> <0..255|auto|full> Control hwmon pwm1/pwm2 (0-255) or pwm*_enable
  curve [idx temp spd]           Show curve table or write curve point (0..14, 0..100, 0..255)
  thermal <0|1|on|off>           Set nv_thermal_target (~55C limit) directly
  charge <normal|custom> [limit] Set charging mode and optional 60-100% limit
  gpu-boost <0..3>               Set discrete GPU Dynamic Boost level
  config show                    Print configured hotkey profile and Quiet thermal policy
  config set-hotkey <mode> [spd] Update KEY_PROG2 target profile and custom speed
  config set-quiet-thermal <0|1> Enable/disable automatic nv_thermal_target in Silent mode
"""


def dispatch(argv: list[str]) -> None:
    cfg = load_config()
    cmd = argv[0] if argv else ""

    if cmd in ("-h", "--help", "help"):
        print(USAGE, end="")
        return

    if cmd == "status":
        as_json = "--json" in argv[1:]
        ensure_driver()
        print_status(cfg, as_json=as_json)
        return

    if cmd == "monitor":
        ensure_driver()
        run_monitor(argv[1] if len(argv) > 1 else "1")
        return

    if cmd == "toggle":
        ensure_root(argv)
        ensure_driver()
        print(toggle_hotkey_profile(cfg))
        return

    if cmd == "mode":
        if len(argv) < 2:
            raise CliError("Usage: aorus-fan mode <0..5|name> [speed]", code=2)
        ensure_root(argv)
        ensure_driver()
        target_mode = parse_mode(argv[1])
        custom_speed = (
            validate_int_range(argv[2], 0, 229, "fan_custom_speed")
            if len(argv) >= 3
            else None
        )
        PREV_STATE_FILE.unlink(missing_ok=True)
        apply_fan_mode(cfg, target_mode, custom_speed)
        print(
            f"Fan mode set to {mode_name(target_mode)} "
            f"(nv_thermal_target={read_fast(SYSFS_DIR / 'nv_thermal_target')})"
        )
        return

    if cmd == "speed":
        if len(argv) < 2:
            raise CliError("Usage: aorus-fan speed <0..229>", code=2)
        ensure_root(argv)
        ensure_driver()
        spd = validate_int_range(argv[1], 0, 229, "fan_custom_speed")
        write_sysfs(SYSFS_DIR / "fan_custom_speed", spd)
        print(f"fan_custom_speed set to {spd}")
        return

    if cmd == "hwmon":
        if len(argv) != 3:
            raise CliError(
                "Usage: aorus-fan hwmon <cpu|gpu> <0..255|auto|full>", code=2
            )
        ensure_root(argv)
        ensure_driver()
        hwmon_dir = find_hwmon_dir()
        if hwmon_dir is None:
            raise CliError("aorus_laptop hwmon interface not found")
        chan_key = argv[1].lower()
        if chan_key in ("cpu", "pwm1"):
            channel = "pwm1"
        elif chan_key in ("gpu", "pwm2"):
            channel = "pwm2"
        else:
            raise CliError(f"Invalid hwmon channel: {argv[1]}", code=2)
        if not (hwmon_dir / channel).exists():
            raise CliError(f"{hwmon_dir / channel} unavailable")
        val_key = argv[2].lower()
        if val_key == "auto":
            write_sysfs(hwmon_dir / f"{channel}_enable", 2)
            print(f"{channel}_enable set to 2")
        elif val_key == "full":
            write_sysfs(hwmon_dir / f"{channel}_enable", 0)
            print(f"{channel}_enable set to 0")
        else:
            duty = validate_int_range(argv[2], 0, 255, channel)
            write_sysfs(hwmon_dir / channel, duty)
            print(f"{channel} set to {duty}/255")
        return

    if cmd == "curve":
        ensure_root(argv)
        ensure_driver()
        if len(argv) == 1:
            print_curve_table()
            return
        if len(argv) != 4:
            raise CliError(
                "Usage: aorus-fan curve [idx 0..14] [temp 0..100] [speed 0..255]",
                code=2,
            )
        idx = validate_int_range(argv[1], 0, 14, "fan_curve_index")
        temp = validate_int_range(argv[2], 0, 100, "temperature")
        spd = validate_int_range(argv[3], 0, 255, "fan speed")
        encoded = spd * 256 + temp
        write_sysfs(SYSFS_DIR / "fan_curve_index", idx)
        write_sysfs(SYSFS_DIR / "fan_curve_data", encoded)
        print(f"Fan curve index {idx} set to {temp}C @ speed {spd} (encoded {encoded})")
        return

    if cmd == "thermal":
        if len(argv) != 2:
            raise CliError("Usage: aorus-fan thermal <0|1|on|off>", code=2)
        ensure_root(argv)
        ensure_driver()
        arg = argv[1].lower()
        if arg in ("1", "on", "enable"):
            set_thermal_target(1)
        elif arg in ("0", "off", "disable"):
            set_thermal_target(0)
        else:
            raise CliError(f"Invalid thermal value: {argv[1]}", code=2)
        print(f"nv_thermal_target set to {read_fast(SYSFS_DIR / 'nv_thermal_target')}")
        return

    if cmd == "charge":
        if len(argv) < 2:
            raise CliError("Usage: aorus-fan charge <normal|custom> [60..100]", code=2)
        ensure_root(argv)
        ensure_driver()
        arg = argv[1].lower()
        if arg in ("0", "normal"):
            write_sysfs(SYSFS_DIR / "charge_mode", 0)
        elif arg in ("1", "custom"):
            write_sysfs(SYSFS_DIR / "charge_mode", 1)
            if len(argv) >= 3:
                limit = validate_int_range(argv[2], 60, 100, "charge_limit")
                write_sysfs(SYSFS_DIR / "charge_limit", limit)
        else:
            raise CliError(f"Invalid charge mode: {argv[1]}", code=2)
        print(
            f"Charge mode={read_fast(SYSFS_DIR / 'charge_mode')}, "
            f"limit={read_fast(SYSFS_DIR / 'charge_limit')}%"
        )
        return

    if cmd == "gpu-boost":
        if len(argv) != 2:
            raise CliError("Usage: aorus-fan gpu-boost <0..3>", code=2)
        ensure_root(argv)
        ensure_driver()
        boost = validate_int_range(argv[1], 0, 3, "gpu_boost")
        write_sysfs(SYSFS_DIR / "gpu_boost", boost)
        print(f"gpu_boost set to {boost}")
        return

    if cmd == "config":
        sub = argv[1] if len(argv) > 1 else "show"
        if sub == "show":
            print(f"HOTKEY_MODE={cfg.hotkey_mode} ({mode_name(cfg.hotkey_mode)})")
            print(f"HOTKEY_CUSTOM_SPEED={cfg.hotkey_custom_speed}")
            print(f"QUIET_THERMAL_TARGET={cfg.quiet_thermal_target}")
            return
        if sub == "set-hotkey":
            if len(argv) < 3:
                raise CliError(
                    "Usage: aorus-fan config set-hotkey <mode> [custom_speed]", code=2
                )
            ensure_root(argv)
            cfg.hotkey_mode = parse_mode(argv[2])
            if len(argv) >= 4:
                cfg.hotkey_custom_speed = validate_int_range(
                    argv[3], 0, 229, "HOTKEY_CUSTOM_SPEED"
                )
            save_config(cfg)
            print(
                f"Saved hotkey target: {mode_name(cfg.hotkey_mode)} "
                f"(speed {cfg.hotkey_custom_speed})"
            )
            return
        if sub == "set-quiet-thermal":
            if len(argv) != 3:
                raise CliError(
                    "Usage: aorus-fan config set-quiet-thermal <0|1>", code=2
                )
            ensure_root(argv)
            cfg.quiet_thermal_target = validate_int_range(
                argv[2], 0, 1, "QUIET_THERMAL_TARGET"
            )
            save_config(cfg)
            print(f"Saved QUIET_THERMAL_TARGET={cfg.quiet_thermal_target}")
            return
        raise CliError(f"Unknown config subcommand: {sub}", code=2)

    if cmd == "":
        ensure_root(argv)
        ensure_driver()
        run_tui()
        return

    raise CliError(f"Unknown command: {cmd} (try --help)", code=1)


def main() -> int:
    try:
        dispatch(sys.argv[1:])
        return 0
    except CliError as exc:
        print(str(exc), file=sys.stderr)
        return exc.code


if __name__ == "__main__":
    raise SystemExit(main())
