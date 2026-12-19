#!/usr/bin/env python3
"""Unit tests for the Python nix-toolkit rewrite (no jq or live Nix required)."""

from __future__ import annotations

import importlib.util
import io
import pathlib
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from unittest import mock

SCRIPT_PATH = pathlib.Path(__file__).with_name("nix-toolkit.py")
SPEC = importlib.util.spec_from_file_location("nix_toolkit", SCRIPT_PATH)
assert SPEC and SPEC.loader
toolkit = importlib.util.module_from_spec(SPEC)
sys.modules["nix_toolkit"] = toolkit
SPEC.loader.exec_module(toolkit)


class TestNixToolkit(unittest.TestCase):
    def test_describe_host_payload_all_branches(self) -> None:
        self.assertIn(
            "WSL",
            toolkit.describe_host_payload(
                {"hostname": "winpooter", "isWSL": True, "hasImpermanence": False}
            ),
        )
        self.assertIn(
            "AORUS hardware laptop",
            toolkit.describe_host_payload(
                {"hostname": "umbreon", "isWSL": False, "hasImpermanence": True}
            ),
        )
        self.assertIn(
            "impermanence",
            toolkit.describe_host_payload(
                {"hostname": "fixture-imp", "isWSL": False, "hasImpermanence": True}
            ),
        )
        self.assertEqual(
            toolkit.describe_host_payload(
                {"hostname": "fixture-plain", "isWSL": False, "hasImpermanence": False}
            ),
            "non-WSL host; no installation workflow is provided",
        )

    def test_select_host_rejects_invalid_and_unknown_names(self) -> None:
        with mock.patch.object(
            toolkit, "read_hosts", return_value=["umbreon", "winpooter"]
        ):
            self.assertEqual(toolkit.select_host("umbreon"), "umbreon")
            with self.assertRaises(toolkit.ToolkitError):
                toolkit.select_host("bad;host")
            with self.assertRaises(toolkit.ToolkitError):
                toolkit.select_host("unknown")

    def test_doctor_reports_repo_checks_read_only(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = pathlib.Path(tmp)
            (root / "flake.nix").write_text("{}\n", encoding="utf-8")
            (root / "justfile").write_text("default:\n", encoding="utf-8")
            secrets = root / "modules" / "features" / "core"
            secrets.mkdir(parents=True)
            (secrets / "secrets.nix").write_text(
                "programs.ssh.knownHosts = {};\n", encoding="utf-8"
            )
            fan_dir = root / "modules" / "packages" / "aorus-fan"
            fan_dir.mkdir(parents=True)
            (fan_dir / "aorus-fan.py").write_text(
                "#!/usr/bin/env python3\n", encoding="utf-8"
            )

            buf = io.StringIO()
            with redirect_stdout(buf):
                toolkit.doctor(root, None)
            out = buf.getvalue()
            self.assertIn("[OK] flake.nix present", out)
            self.assertIn("[OK] GitHub SSH host key pinned", out)
            self.assertIn("[OK] aorus-fan Python rewrite", out)

    def test_read_hosts_rejects_malformed_json(self) -> None:
        fake = mock.Mock(returncode=0, stdout="{not-json", stderr="")
        with (
            mock.patch.object(toolkit, "run_nix", return_value=fake),
            self.assertRaises(toolkit.ToolkitError),
        ):
            toolkit.read_hosts()

    def test_inputs_task_formats_plain_tsv_without_tty(self) -> None:
        fake = mock.Mock(
            returncode=0,
            stdout='{"locks":{"nodes":{"root":{},"nixpkgs":{"locked":{"rev":"abcdef1234567890"}}}}}',
            stderr="",
        )
        buf = io.StringIO()
        with (
            mock.patch.object(toolkit, "run_cmd", return_value=fake),
            redirect_stdout(buf),
        ):
            toolkit.run_inputs_task(None)
        self.assertIn("nixpkgs\tabcdef1234567890", buf.getvalue())


if __name__ == "__main__":
    unittest.main()
