#!/usr/bin/env python3
"""Interactive, safety-focused toolkit for the ell0uz/nix-config flake.

Replaces the legacy Bash script with Python + Rich tables/panels while dropping
the jq dependency and preserving gum interactive chooser/confirm compatibility.
"""

from __future__ import annotations

import json
import os
import platform
import re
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

PROGRAM_NAME = "nix-toolkit"
HOST_NAME_RE = re.compile(r"^[a-zA-Z0-9_-]+$")

# Catppuccin Macchiato palette
C_TEXT = "#cad3f5"
C_SUB = "#a5adcb"
C_BORDER = "#8aadf4"
C_ACCENT = "#c6a0f6"
C_OK = "#a6da95"
C_WARN = "#eed49f"
C_ERR = "#ed8796"
C_MUTED = "#6e738d"

GUIDE_TOPICS = {
    "operations": "docs/operations.md",
    "recovery": "docs/operations.md",
    "install": "docs/install.md",
    "secrets": "docs/secrets.md",
    "architecture": "docs/architecture.md",
    "module-example": "docs/module-example.md",
}

MAINTENANCE_TASKS = (
    "test",
    "flake-check",
    "format",
    "history",
    "inputs",
    "verify-store",
    "gc",
    "clean-generations",
    "update-inputs",
)


class ToolkitError(Exception):
    def __init__(self, message: str, code: int = 2) -> None:
        super().__init__(message)
        self.code = code


def make_console() -> Console | None:
    if not HAS_RICH or not sys.stdout.isatty():
        return None
    return Console()


def has_tty() -> bool:
    return sys.stdin.isatty() and sys.stderr.isatty()


def has_stdout_tty() -> bool:
    return sys.stdin.isatty() and sys.stdout.isatty()


def require_tty(action: str) -> None:
    if not has_tty():
        raise ToolkitError(
            f"{action} requires a terminal; use --help for explicit non-interactive usage"
        )


def run_cmd(
    args: list[str],
    *,
    capture: bool = False,
    capture_stdout: bool = False,
    check: bool = False,
    cwd: Path | None = None,
) -> subprocess.CompletedProcess[str]:
    try:
        kwargs: dict[str, object] = {
            "text": True,
            "cwd": cwd,
        }
        if capture:
            kwargs["capture_output"] = True
        elif capture_stdout:
            kwargs["stdout"] = subprocess.PIPE
        return subprocess.run(args, check=check, **kwargs)  # type: ignore[arg-type]
    except FileNotFoundError as exc:
        raise ToolkitError(f"required command not found: {args[0]}", code=127) from exc


def run_nix(
    args: list[str], *, capture: bool = False, capture_stdout: bool = False
) -> subprocess.CompletedProcess[str]:
    return run_cmd(
        ["nix", "--accept-flake-config", *args],
        capture=capture,
        capture_stdout=capture_stdout,
    )


def repository_root() -> Path:
    proc = run_cmd(["git", "rev-parse", "--show-toplevel"], capture=True)
    if proc.returncode != 0 or not proc.stdout.strip():
        raise ToolkitError("run this command from inside a nix-config checkout")
    root = Path(proc.stdout.strip())
    if not (root / "flake.nix").is_file() or not (root / "justfile").is_file():
        raise ToolkitError(
            "the current Git checkout does not contain this flake and justfile"
        )
    return root


def read_hosts() -> list[str]:
    proc = run_nix(
        [
            "eval",
            "--json",
            "--no-write-lock-file",
            "--apply",
            "builtins.attrNames",
            ".#nixosConfigurations",
        ],
        capture_stdout=True,
    )
    if proc.returncode != 0:
        raise ToolkitError(
            "could not read nixosConfigurations from this flake",
            code=proc.returncode or 1,
        )
    try:
        data = json.loads(proc.stdout)
    except json.JSONDecodeError as exc:
        raise ToolkitError("flake returned an invalid host list", code=1) from exc
    if not isinstance(data, list) or not all(isinstance(item, str) for item in data):
        raise ToolkitError("flake returned an invalid host list", code=1)
    return data


def describe_host_payload(payload: dict[str, object]) -> str:
    if payload.get("isWSL"):
        return "WSL; assumes an already-provisioned distribution; no Disko workflow"
    if payload.get("hostname") == "umbreon":
        return "AORUS hardware laptop; Umbreon Disko provisioning is manual"
    if payload.get("hasImpermanence"):
        return "non-WSL host with impermanence; installation is not automated"
    return "non-WSL host; no installation workflow is provided"


def read_host_details(host: str) -> dict[str, object]:
    proc = run_nix(
        [
            "eval",
            "--json",
            "--no-write-lock-file",
            f".#nixosConfigurations.{host}.config.dendrix",
        ],
        capture_stdout=True,
    )
    if proc.returncode != 0:
        raise ToolkitError(
            f"could not read configuration details for host {host}",
            code=proc.returncode or 1,
        )
    try:
        data = json.loads(proc.stdout)
    except json.JSONDecodeError as exc:
        raise ToolkitError(
            f"invalid configuration JSON for host {host}", code=1
        ) from exc
    if not isinstance(data, dict):
        raise ToolkitError(f"invalid configuration object for host {host}", code=1)
    return data


def list_hosts(console: Console | None) -> None:
    if console is not None:
        console.print(f"[{C_MUTED}]Evaluating configured NixOS hosts...[/]")
    hosts = read_hosts()
    rows: list[tuple[str, dict[str, object], str]] = []
    for host in hosts:
        if console is not None:
            console.print(f"[{C_MUTED}]Reading configuration details for {host}...[/]")
        details = read_host_details(host)
        rows.append((host, details, describe_host_payload(details)))

    if console is None:
        print("Configured NixOS outputs:")
        for host, _, description in rows:
            print(f"  {host} -- {description}")
        return

    table = Table(
        title=f"[bold {C_ACCENT}]Configured NixOS Outputs[/]",
        box=box.ROUNDED,
        border_style=C_BORDER,
        header_style=f"bold {C_SUB}",
    )
    table.add_column("Host", style=f"bold {C_TEXT}")
    table.add_column("Type")
    table.add_column("Impermanence")
    table.add_column("Notes", style=C_SUB)
    for host, details, description in rows:
        host_type = (
            Text("WSL", style=C_BORDER)
            if details.get("isWSL")
            else Text("Bare-metal", style=C_ACCENT)
        )
        imp = (
            Text("Yes", style=C_OK)
            if details.get("hasImpermanence")
            else Text("No", style=C_MUTED)
        )
        table.add_row(host, host_type, imp, description)
    console.print(table)


def gum_choose(header: str, options: list[str]) -> str | None:
    if shutil.which("gum"):
        proc = subprocess.run(
            ["gum", "choose", "--header", header],
            input="\n".join(options) + "\n",
            stdout=subprocess.PIPE,
            text=True,
            check=False,
        )
        if proc.returncode != 0:
            return None
        choice = proc.stdout.strip()
        return choice if choice else None

    print(f"\n{header}", file=sys.stderr)
    for idx, item in enumerate(options, start=1):
        print(f"  {idx}) {item}", file=sys.stderr)
    try:
        raw = input(f"Select [1-{len(options)}]: ").strip()
    except (EOFError, KeyboardInterrupt):
        return None
    if raw.isdigit() and 1 <= int(raw) <= len(options):
        return options[int(raw) - 1]
    return None


def confirm_or_cancel(prompt: str, console: Console | None) -> bool:
    if console:
        console.print(
            Panel(
                Text(prompt, style=C_TEXT),
                title=f"[bold {C_WARN}]Confirmation Required[/]",
                border_style=C_WARN,
                box=box.ROUNDED,
            )
        )
    if shutil.which("gum"):
        proc = subprocess.run(["gum", "confirm", prompt], check=False)
        if proc.returncode == 0:
            return True
        if proc.returncode == 1:
            print("Cancelled; no command was run.")
            return False
        raise ToolkitError(
            f"confirmation failed with exit code {proc.returncode}",
            code=proc.returncode,
        )

    try:
        raw = input(f"{prompt} [y/N]: ").strip().lower()
    except (EOFError, KeyboardInterrupt):
        raw = ""
    if raw in ("y", "yes"):
        return True
    print("Cancelled; no command was run.")
    return False


def select_host(requested: str) -> str:
    hosts = read_hosts()
    if requested:
        if not HOST_NAME_RE.match(requested):
            raise ToolkitError(f"invalid host name: {requested}")
        if requested not in hosts:
            raise ToolkitError(
                f"{requested} is not a configured NixOS output; available hosts: {' '.join(hosts)} "
            )
        return requested
    require_tty("host selection")
    choice = gum_choose("Choose a configured NixOS host", hosts)
    if not choice:
        raise ToolkitError("no host was selected")
    return choice


def choose_rebuild_action(requested: str) -> str:
    if requested:
        if requested not in ("evaluate", "build", "switch"):
            raise ToolkitError(
                f"unknown rebuild action '{requested}' (choose evaluate, build, or switch)"
            )
        return requested
    require_tty("rebuild action selection")
    choice = gum_choose(
        "Choose an operation",
        ["Evaluate only", "Build only", "Switch (activate this system)"],
    )
    mapping = {
        "Evaluate only": "evaluate",
        "Build only": "build",
        "Switch (activate this system)": "switch",
    }
    action = mapping.get(choice or "")
    if not action:
        raise ToolkitError("no rebuild action was selected")
    return action


def run_rebuild(host: str, action: str, console: Console | None) -> None:
    if action == "evaluate":
        print(f"Command: just eval-host {host}")
        proc = run_cmd(["just", "eval-host", host])
        if proc.returncode != 0:
            raise ToolkitError(f"just eval-host {host} failed", code=proc.returncode)
        return

    if action == "build":
        print(f"Command: just build-host {host}")
        proc = run_cmd(["just", "build-host", host])
        if proc.returncode != 0:
            raise ToolkitError(f"just build-host {host} failed", code=proc.returncode)
        return

    if os.uname().sysname != "Linux" or not shutil.which("nixos-rebuild"):
        raise ToolkitError(
            "activation requires a Linux system with nixos-rebuild available; evaluation and builds remain supported"
        )

    command_text = f"sudo nixos-rebuild switch --flake .#{host}"
    print(f"Command: {command_text}", file=sys.stderr)
    hostname_proc = run_cmd(["hostname", "-s"], capture=True)
    current_host = (
        hostname_proc.stdout.strip() if hostname_proc.returncode == 0 else "unknown"
    )

    if current_host != host:
        print(
            f"WARNING: {host} differs from the running hostname {current_host}.",
            file=sys.stderr,
        )
        print(
            "This command activates the selected flake configuration on this machine; it does not target a remote host.",
            file=sys.stderr,
        )
        require_tty("cross-host activation")
        if not confirm_or_cancel("Continue with this cross-host activation?", console):
            return

    require_tty("system activation")
    if not confirm_or_cancel(f"Run exactly: {command_text} ?", console):
        return
    proc = run_cmd(["sudo", "nixos-rebuild", "switch", "--flake", f".#{host}"])
    if proc.returncode != 0:
        raise ToolkitError("system switch failed", code=proc.returncode)


def rebuild(args: list[str], console: Console | None) -> None:
    host = ""
    action = ""
    idx = 0
    while idx < len(args):
        token = args[idx]
        if token == "--host":
            if idx + 1 >= len(args):
                raise ToolkitError("--host requires a host name")
            host = args[idx + 1]
            idx += 2
        elif token == "--action":
            if idx + 1 >= len(args):
                raise ToolkitError("--action requires evaluate, build, or switch")
            action = args[idx + 1]
            idx += 2
        elif token == "--help":
            print(USAGE, end="")
            return
        else:
            raise ToolkitError(f"unexpected rebuild argument '{token}'")

    selected_host = select_host(host)
    selected_action = choose_rebuild_action(action)
    run_rebuild(selected_host, selected_action, console)


MAINTENANCE_HELP = """Maintenance tasks:
  test              Run the existing just test evaluation.
  flake-check       Run nix flake check.
  format            Run just fmt (modifies files; confirmation required).
  history           Show system profile generations.
  inputs            Show locked input names and revisions.
  verify-store      Run just verify-store.
  gc                Run just gc (removes old generations, then collects unreachable store paths).
  clean-generations Run just clean (wipes system and user profile history).
  update-inputs     Run just up (updates and commits flake.lock).
"""


def run_inputs_task(console: Console | None) -> None:
    print(
        "Command: nix flake metadata --json --no-write-lock-file (showing names and revisions only)"
    )
    proc = run_cmd(
        ["nix", "flake", "metadata", "--json", "--no-write-lock-file"],
        capture_stdout=True,
    )
    if proc.returncode != 0:
        raise ToolkitError(
            "could not inspect flake metadata", code=proc.returncode or 1
        )
    try:
        metadata = json.loads(proc.stdout)
        nodes = metadata.get("locks", {}).get("nodes", {})
    except (json.JSONDecodeError, AttributeError) as exc:
        raise ToolkitError("flake metadata returned invalid JSON", code=1) from exc

    items = sorted(
        (
            name,
            str(node.get("locked", {}).get("rev") or "no revision"),
        )
        for name, node in nodes.items()
        if name != "root" and isinstance(node, dict)
    )

    if console is None:
        for name, rev in items:
            print(f"{name}\t{rev}")
        return

    table = Table(
        title=f"[bold {C_ACCENT}]Locked Flake Inputs ({len(items)})[/]",
        box=box.ROUNDED,
        border_style=C_BORDER,
        header_style=f"bold {C_SUB}",
    )
    table.add_column("Input", style=f"bold {C_TEXT}")
    table.add_column("Locked Revision", style=C_OK)
    for name, rev in items:
        short_rev = rev[:12] if len(rev) > 12 and rev != "no revision" else rev
        table.add_row(name, short_rev)
    console.print(table)


def run_maintenance(task: str, console: Console | None) -> None:
    if task in ("help", "--help"):
        print(MAINTENANCE_HELP, end="")
        return
    if task == "test":
        print("Command: just test")
        proc = run_cmd(["just", "test"])
        if proc.returncode != 0:
            raise ToolkitError("just test failed", code=proc.returncode)
        return
    if task == "flake-check":
        print("Command: nix flake check --show-trace")
        proc = run_nix(["flake", "check", "--show-trace"])
        if proc.returncode != 0:
            raise ToolkitError("nix flake check failed", code=proc.returncode)
        return
    if task == "format":
        print("Command: just fmt (modifies repository files)", file=sys.stderr)
        require_tty("formatting confirmation")
        if not confirm_or_cancel("Format this checkout with just fmt?", console):
            return
        proc = run_nix(["fmt"])
        if proc.returncode != 0:
            raise ToolkitError("nix fmt failed", code=proc.returncode)
        return
    if task == "history":
        print("Command: just history")
        proc = run_cmd(["just", "history"])
        if proc.returncode != 0:
            raise ToolkitError("just history failed", code=proc.returncode)
        return
    if task == "inputs":
        run_inputs_task(console)
        return
    if task == "verify-store":
        print("Command: just verify-store")
        proc = run_cmd(["just", "verify-store"])
        if proc.returncode != 0:
            raise ToolkitError("just verify-store failed", code=proc.returncode)
        return
    if task == "gc":
        print(
            "This invokes: sudo nix-collect-garbage --delete-older-than 7d",
            file=sys.stderr,
        )
        print(
            "              nix-collect-garbage --delete-older-than 7d", file=sys.stderr
        )
        print(
            "Command: just gc (removes old generations, then collects unreachable store paths)",
            file=sys.stderr,
        )
        require_tty("garbage-collection confirmation")
        if not confirm_or_cancel(
            "Run both garbage-collection commands above?", console
        ):
            return
        proc = run_cmd(["just", "gc"])
        if proc.returncode != 0:
            raise ToolkitError("just gc failed", code=proc.returncode)
        return
    if task == "clean-generations":
        print(
            "This invokes: sudo nix profile wipe-history --profile /nix/var/nix/profiles/system",
            file=sys.stderr,
        )
        print(
            '              nix profile wipe-history --profile "${XDG_STATE_HOME:-$HOME/.local/state}/nix/profiles/home-manager"',
            file=sys.stderr,
        )
        print(
            "Command: just clean (removes profile history and rollback options)",
            file=sys.stderr,
        )
        require_tty("generation-cleanup confirmation")
        if not confirm_or_cancel(nix
            "Wipe system and home-manager generation history?", console
        ):
            return
        proc = run_cmd(["just", "clean"])
        if proc.returncode != 0:
            raise ToolkitError("just clean failed", code=proc.returncode)
        return
    if task == "update-inputs":
        print("This invokes: just up", file=sys.stderr)
        print("Command: just up (updates flake.lock and commits it)", file=sys.stderr)
        require_tty("input-update confirmation")
        if not confirm_or_cancel("Update all locked flake inputs?", console):
            return
        proc = run_cmd(["just", "up"])
        if proc.returncode != 0:
            raise ToolkitError("just up failed", code=proc.returncode)
        return
    raise ToolkitError(
        f"unknown maintenance task '{task}'; use 'nix-toolkit maintenance --help'"
    )


def maintenance(args: list[str], console: Console | None) -> None:
    if len(args) > 1:
        raise ToolkitError("maintenance accepts at most one task")
    task = args[0] if args else ""
    if not task:
        require_tty("maintenance task selection")
        task = gum_choose("Choose a maintenance task", list(MAINTENANCE_TASKS)) or ""
        if not task:
            raise ToolkitError("no maintenance task was selected")
    run_maintenance(task, console)


def guide(args: list[str]) -> None:
    if len(args) > 1:
        raise ToolkitError("guide accepts at most one topic")
    topic = args[0] if args else ""
    if not topic:
        require_tty("guide selection")
        topic = (
            gum_choose(
                "Choose a guide (documentation only)",
                [
                    "operations",
                    "install",
                    "recovery",
                    "secrets",
                    "architecture",
                    "module-example",
                ],
            )
            or ""
        )
    doc_rel = GUIDE_TOPICS.get(topic)
    if not doc_rel:
        raise ToolkitError(
            f"unknown guide '{topic}'; choose operations, install, recovery, secrets, architecture, or module-example"
        )
    doc_path = Path(doc_rel)
    if not doc_path.is_file():
        raise ToolkitError(f"guide file not found: {doc_rel}")
    print(f"Documentation only: {doc_rel}")
    if has_stdout_tty() and shutil.which("leaf"):
        run_cmd(["leaf", doc_rel])
    else:
        print(doc_path.read_text(encoding="utf-8", errors="replace"), end="")


def _tool_version(cmd: str) -> str:
    if not shutil.which(cmd):
        return "missing"
    proc = run_cmd([cmd, "--version"], capture=True)
    line = (proc.stdout or proc.stderr).splitlines()
    return line[0].strip() if line else "installed"


def status_view(root: Path, console: Console | None) -> None:
    hostname_proc = run_cmd(["hostname", "-s"], capture=True)
    hostname = (
        hostname_proc.stdout.strip()
        if hostname_proc.returncode == 0
        else platform.node()
    )
    git_proc = run_cmd(["git", "status", "--short", "--branch"], capture=True)
    git_output = git_proc.stdout.strip()
    nix_ver = _tool_version("nix")
    just_ver = _tool_version("just")
    gum_ver = _tool_version("gum")

    if console is None:
        print(f"Repository: {root}")
        print(f"Running hostname: {hostname}")
        print("\nGit status:")
        print(git_output)
        print("\nTool versions:")
        print(nix_ver)
        print(just_ver)
        print(gum_ver)
        return

    lines = git_output.splitlines()
    branch = lines[0].removeprefix("## ").strip() if lines else "unknown"
    dirty_count = max(0, len(lines) - 1)
    dirty_text = (
        Text("clean", style=C_OK)
        if dirty_count == 0
        else Text(f"{dirty_count} modified", style=C_WARN)
    )

    grid = Table.grid(padding=(0, 2))
    grid.add_column(style=f"bold {C_SUB}")
    grid.add_column(style=C_TEXT)
    grid.add_row("Repository", str(root))
    grid.add_row("Hostname", hostname)
    grid.add_row("Kernel", f"{platform.system()} {platform.release()}")
    grid.add_row(
        "Git Branch",
        f"{branch} ",
    )
    grid.add_row("Worktree", dirty_text)
    grid.add_row("nix", nix_ver)
    grid.add_row("just", just_ver)
    grid.add_row("gum", gum_ver)

    console.print(
        Panel(
            grid,
            title=f"[bold {C_ACCENT}]nix-config Status[/]",
            border_style=C_BORDER,
            box=box.ROUNDED,
            padding=(1, 2),
        )
    )


def doctor(root: Path, console: Console | None) -> None:
    """Read-only environment & repo hygiene checks."""
    leaf_path = shutil.which("leaf")
    checks: list[tuple[str, bool, str]] = [
        ("flake.nix present", (root / "flake.nix").is_file(), str(root / "flake.nix")),
        ("justfile present", (root / "justfile").is_file(), str(root / "justfile")),
        ("nix available", shutil.which("nix") is not None, _tool_version("nix")),
        ("just available", shutil.which("just") is not None, _tool_version("just")),
        ("git available", shutil.which("git") is not None, _tool_version("git")),
        (
            "gum available (optional)",
            shutil.which("gum") is not None,
            _tool_version("gum"),
        ),
        ("leaf available (optional)", leaf_path is not None, leaf_path or "missing"),
    ]

    secrets_file = root / "modules" / "features" / "core" / "secrets.nix"
    ssh_pinned = secrets_file.is_file() and "knownHosts" in secrets_file.read_text(
        encoding="utf-8", errors="replace"
    )
    checks.append(
        ("GitHub SSH host key pinned", ssh_pinned, "modules/features/core/secrets.nix")
    )

    aorus_py = root / "modules" / "packages" / "aorus-fan" / "aorus-fan.py"
    checks.append(
        (
            "aorus-fan Python rewrite",
            aorus_py.is_file(),
            str(aorus_py.relative_to(root)),
        )
    )

    if console is None:
        print("nix-toolkit doctor (read-only):")
        for label, ok, detail in checks:
            tag = "OK" if ok else "WARN"
            print(f"  [{tag}] {label}: {detail}")
        return

    table = Table(
        title=f"[bold {C_ACCENT}]nix-toolkit Doctor (read-only)[/]",
        box=box.ROUNDED,
        border_style=C_BORDER,
        header_style=f"bold {C_SUB}",
    )
    table.add_column("Check", style=C_TEXT)
    table.add_column("Status")
    table.add_column("Detail", style=C_SUB)
    for label, ok, detail in checks:
        badge = (
            Text("PASS", style=f"bold {C_OK}")
            if ok
            else Text("WARN", style=f"bold {C_WARN}")
        )
        table.add_row(label, badge, detail)
    console.print(table)


def menu(root: Path, console: Console | None) -> None:
    require_tty("menu")
    choice = gum_choose(
        "nix-config toolkit",
        [
            "Show configured hosts",
            "Evaluate, build, or switch a host",
            "Run checks and maintenance",
            "Read installation and recovery guides",
            "Show status",
            "Run read-only doctor checks",
            "Quit",
        ],
    )
    if choice == "Show configured hosts":
        list_hosts(console)
    elif choice == "Evaluate, build, or switch a host":
        rebuild([], console)
    elif choice == "Run checks and maintenance":
        maintenance([], console)
    elif choice == "Read installation and recovery guides":
        guide([])
    elif choice == "Show status":
        status_view(root, console)
    elif choice == "Run read-only doctor checks":
        doctor(root, console)
    elif choice == "Quit":
        return
    else:
        raise ToolkitError("no menu item was selected")


USAGE = """Usage:
  nix-toolkit [--help]
  nix-toolkit menu
  nix-toolkit hosts
  nix-toolkit rebuild [--host HOST] [--action evaluate|build|switch]
  nix-toolkit maintenance [test|flake-check|format|history|inputs|verify-store|gc|clean-generations|update-inputs]
  nix-toolkit guide [operations|install|recovery|secrets|architecture|module-example]
  nix-toolkit status
  nix-toolkit doctor

Interactive commands require a terminal. Without one, provide the host/action,
read-only maintenance task, or guide topic explicitly. Activation and
mutating maintenance tasks always require interactive confirmation.

The install guide is documentation only. This tool never runs Disko,
partitioning, formatting, nixos-install, or secret-management commands.
"""


def dispatch(argv: list[str]) -> None:
    console = make_console()
    cmd = argv[0] if argv else "menu"
    if cmd in ("--help", "-h", "help"):
        print(USAGE, end="")
        return

    rest = argv[1:]
    root = repository_root()
    os.chdir(root)

    if cmd == "menu":
        if rest:
            raise ToolkitError("menu accepts no arguments")
        menu(root, console)
    elif cmd == "hosts":
        if rest:
            raise ToolkitError("hosts accepts no arguments")
        list_hosts(console)
    elif cmd == "rebuild":
        rebuild(rest, console)
    elif cmd == "maintenance":
        maintenance(rest, console)
    elif cmd == "guide":
        guide(rest)
    elif cmd == "status":
        if rest:
            raise ToolkitError("status accepts no arguments")
        status_view(root, console)
    elif cmd == "doctor":
        if rest:
            raise ToolkitError("doctor accepts no arguments")
        doctor(root, console)
    else:
        raise ToolkitError(f"unknown command '{cmd}'; use --help")


def main() -> int:
    try:
        dispatch(sys.argv[1:])
        return 0
    except KeyboardInterrupt:
        print("\nCancelled.", file=sys.stderr)
        return 130
    except ToolkitError as exc:
        print(f"{PROGRAM_NAME}: {exc}", file=sys.stderr)
        return exc.code


if __name__ == "__main__":
    raise SystemExit(main())
