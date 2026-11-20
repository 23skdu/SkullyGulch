#!/usr/bin/env python3
"""Unit tests for the deterministic procedural sprite generator."""

from __future__ import annotations

import importlib.util
import json
import struct
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GENERATOR_PATH = ROOT / "scripts" / "generate_sprites.py"

spec = importlib.util.spec_from_file_location("generate_sprites", GENERATOR_PATH)
generator = importlib.util.module_from_spec(spec)
assert spec.loader is not None
sys.modules["generate_sprites"] = generator
spec.loader.exec_module(generator)


def png_info(data: bytes) -> tuple[int, int, int]:
    assert data.startswith(generator.PNG_SIGNATURE)
    width, height = struct.unpack(">II", data[16:24])
    color_type = data[25]
    return width, height, color_type


class SpriteGeneratorTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        with (ROOT / "assets" / "sprites" / "manifest.json").open(encoding="utf-8") as handle:
            self.manifest = json.load(handle)

    def tearDown(self) -> None:
        self.temp.cleanup()

    def test_every_manifest_id_has_a_renderer(self) -> None:
        for entry in self.manifest["assets"]:
            self.assertIn(entry["id"], generator.RENDERERS)

    def test_render_produces_transparent_rgba_png(self) -> None:
        data = generator.render_sprite("player.skully")
        width, height, color_type = png_info(data)
        self.assertEqual((width, height), (1024, 1024))
        self.assertEqual(color_type, 6)
        self.assertGreater(len(data), 20 * 1024)

    def test_rendering_is_deterministic(self) -> None:
        first = generator.render_sprite("boss.snek")
        second = generator.render_sprite("boss.snek")
        self.assertEqual(first, second)

    def test_new_cast_renderers_are_distinct(self) -> None:
        asset_ids = [
            "sidekick.macaroni",
            "enemy.sand_rat",
            "enemy.sneklet",
            "environment.tumbleweed",
        ]
        rendered = [generator.render_sprite(asset_id) for asset_id in asset_ids]
        self.assertEqual(len(set(rendered)), len(asset_ids))
        for data in rendered:
            self.assertEqual(png_info(data), (1024, 1024, 6))

    def test_menu_background_is_deterministic_and_opaque(self) -> None:
        first = generator.render_sprite("ui.main_menu_background")
        second = generator.render_sprite("ui.main_menu_background")
        self.assertEqual(first, second)
        self.assertEqual(png_info(first), (1024, 1024, 6))
        self.assertGreater(len(first), 50 * 1024)

    def test_aboot_boot_icon_is_deterministic_and_transparent(self) -> None:
        first = generator.render_sprite("ui.aboot_boot")
        second = generator.render_sprite("ui.aboot_boot")
        self.assertEqual(first, second)
        self.assertEqual(png_info(first), (1024, 1024, 6))
        self.assertGreater(len(first), 10 * 1024)

    def test_hooch_boss_sprite_is_distinct_and_transparent(self) -> None:
        hooch = generator.render_sprite("boss.hooch")
        snek = generator.render_sprite("boss.snek")
        self.assertEqual(hooch, generator.render_sprite("boss.hooch"))
        self.assertNotEqual(hooch, snek)
        self.assertEqual(png_info(hooch), (1024, 1024, 6))
        self.assertGreater(len(hooch), 20 * 1024)

    def test_unknown_asset_id_raises(self) -> None:
        with self.assertRaises(ValueError):
            generator.render_sprite("enemy.unknown")

    def test_generate_from_manifest_writes_all_files(self) -> None:
        written = generator.generate_from_manifest(self.root, self.manifest)
        self.assertEqual(len(written), 20)
        for entry in self.manifest["assets"]:
            path = self.root / entry["path"]
            self.assertTrue(path.is_file())
            self.assertEqual(png_info(path.read_bytes()), (1024, 1024, 6))

    def test_generate_from_manifest_skips_existing_without_force(self) -> None:
        generator.generate_from_manifest(self.root, self.manifest)
        self.assertEqual(generator.generate_from_manifest(self.root, self.manifest), [])
        forced = generator.generate_from_manifest(self.root, self.manifest, force=True)
        self.assertEqual(len(forced), 20)

    def test_only_filters_asset_ids(self) -> None:
        written = generator.generate_from_manifest(
            self.root, self.manifest, only=["enemy.grave_hound"]
        )
        self.assertEqual(len(written), 1)
        self.assertTrue((self.root / "assets/sprites/enemies/grave_hound.png").is_file())
        self.assertFalse((self.root / "assets/sprites/boss/snek.png").exists())


if __name__ == "__main__":
    unittest.main()
