#!/usr/bin/env python3
"""Unit tests for the Makefile verification scripts (stdlib only)."""

from __future__ import annotations

import importlib.util
import json
import struct
import sys
import tempfile
import unittest
import zlib
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[2]
SCRIPTS = ROOT / "scripts"


def load_module(name: str):
    path = SCRIPTS / f"{name}.py"
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    sys.modules[name] = module
    spec.loader.exec_module(module)
    return module


def png_chunk(kind: bytes, data: bytes) -> bytes:
    return (
        struct.pack(">I", len(data))
        + kind
        + data
        + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
    )


def make_png(width: int = 1024, height: int = 1024, color_type: int = 6) -> bytes:
    ihdr = struct.pack(">IIBBBBB", width, height, 8, color_type, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + png_chunk(b"IHDR", ihdr)
        + png_chunk(b"IDAT", b"\x00" * 24_000)
        + png_chunk(b"IEND", b"")
    )


class CheckAssetsTests(unittest.TestCase):
    def setUp(self) -> None:
        self.module = load_module("check_assets")
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)

    def tearDown(self) -> None:
        self.temp.cleanup()

    def test_read_png_header(self) -> None:
        path = self.root / "sprite.png"
        path.write_bytes(make_png(1024, 768))
        self.assertEqual(self.module.read_png_header(path), (1024, 768, 6))
        self.assertTrue(self.module.has_transparency(path))

    def test_ready_asset_missing_is_an_error(self) -> None:
        manifest = {
            "assets": [
                {
                    "id": "boss.snek",
                    "path": "assets/sprites/boss/snek.png",
                    "status": "ready",
                    "expected_width": 1024,
                    "expected_height": 1024,
                    "requires_alpha": True,
                }
            ]
        }
        errors, pending = self.module.validate_manifest(self.root, manifest)
        self.assertEqual(len(errors), 1)
        self.assertEqual(pending, [])

    def test_pending_asset_missing_is_reported_not_failed(self) -> None:
        manifest = {
            "assets": [
                {
                    "id": "player.skully",
                    "path": "assets/sprites/characters/skully_gulch.png",
                    "status": "pending",
                }
            ]
        }
        errors, pending = self.module.validate_manifest(self.root, manifest)
        self.assertEqual(errors, [])
        self.assertEqual(pending, ["player.skully"])

    def test_opaque_png_is_rejected(self) -> None:
        path = self.root / "opaque.png"
        path.write_bytes(make_png(color_type=2))
        manifest = {
            "assets": [
                {
                    "id": "opaque",
                    "path": "opaque.png",
                    "status": "ready",
                    "expected_width": 1024,
                    "expected_height": 1024,
                    "requires_alpha": True,
                }
            ]
        }
        errors, _pending = self.module.validate_manifest(self.root, manifest)
        self.assertTrue(any("alpha" in error for error in errors))

    def test_project_manifest_is_parseable(self) -> None:
        with (ROOT / "assets" / "sprites" / "manifest.json").open(encoding="utf-8") as handle:
            manifest = json.load(handle)
        errors, pending = self.module.validate_manifest(ROOT, manifest)
        self.assertEqual(errors, [])
        self.assertEqual(pending, [])
        self.assertEqual(len(manifest["assets"]), 20)


class CheckCoverageTests(unittest.TestCase):
    def setUp(self) -> None:
        self.module = load_module("check_coverage")
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        (self.root / "scripts" / "core").mkdir(parents=True)
        (self.root / "tests" / "unit").mkdir(parents=True)

    def tearDown(self) -> None:
        self.temp.cleanup()

    def test_full_coverage_passes(self) -> None:
        (self.root / "scripts" / "core" / "widget.gd").write_text(
            "class_name Widget\nsignal ping()\nfunc work() -> int:\n\tping.emit()\n\treturn 1\n",
            encoding="utf-8",
        )
        (self.root / "tests" / "unit" / "test_widget.gd").write_text(
            "extends GutTest\nfunc test_work():\n\tassert_eq(Widget.new().work(), 1)\n"
            "\tassert_signal_emitted(null, 'ping')\n# ping work\n",
            encoding="utf-8",
        )
        gaps, checked = self.module.check_core(self.root)
        self.assertEqual(gaps, [])
        self.assertEqual(checked, 1)

    def test_missing_test_is_a_gap(self) -> None:
        (self.root / "scripts" / "core" / "widget.gd").write_text(
            "class_name Widget\nfunc work() -> int:\n\treturn 1\n", encoding="utf-8"
        )
        gaps, _checked = self.module.check_core(self.root)
        self.assertTrue(any("missing" in gap for gap in gaps))

    def test_missing_api_reference_is_a_gap(self) -> None:
        (self.root / "scripts" / "core" / "widget.gd").write_text(
            "class_name Widget\nsignal ping()\nfunc work() -> int:\n\treturn 1\n",
            encoding="utf-8",
        )
        (self.root / "tests" / "unit" / "test_widget.gd").write_text(
            "extends GutTest\nfunc test_nothing():\n\tpass_test('nothing')\n",
            encoding="utf-8",
        )
        gaps, _checked = self.module.check_core(self.root)
        self.assertTrue(any("work" in gap for gap in gaps))
        self.assertTrue(any("ping" in gap for gap in gaps))

    def test_project_core_is_fully_covered(self) -> None:
        gaps, checked = self.module.check_core(ROOT)
        self.assertEqual(gaps, [])
        self.assertGreaterEqual(checked, 5)


class CheckDeadcodeTests(unittest.TestCase):
    def setUp(self) -> None:
        self.module = load_module("check_deadcode")
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        (self.root / "scripts").mkdir(parents=True)
        (self.root / "docs").mkdir()

    def tearDown(self) -> None:
        self.temp.cleanup()

    def test_referenced_script_is_not_dead(self) -> None:
        (self.root / "scripts" / "widget.gd").write_text(
            "class_name Widget\n", encoding="utf-8"
        )
        (self.root / "docs" / "design.md").write_text(
            "Uses Widget in the HUD.", encoding="utf-8"
        )
        with mock.patch.dict("os.environ", {"PROJECT_ROOT": str(self.root)}):
            self.assertEqual(self.module.main([]), 0)

    def test_unreferenced_script_is_dead(self) -> None:
        (self.root / "scripts" / "widget.gd").write_text(
            "class_name Widget\n", encoding="utf-8"
        )
        with mock.patch.dict("os.environ", {"PROJECT_ROOT": str(self.root)}):
            self.assertEqual(self.module.main([]), 1)


if __name__ == "__main__":
    unittest.main()
