from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from scripts import generate_ui_atlas


class GenerateUiAtlasTests(unittest.TestCase):
    def test_generate_hud_frame_atlas_is_deterministic_rgba_png(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            a = generate_ui_atlas.generate_hud_frame_atlas(Path(tmp) / "a.png")
            b = generate_ui_atlas.generate_hud_frame_atlas(Path(tmp) / "b.png")
            raw_a = a.read_bytes()
            self.assertEqual(raw_a, b.read_bytes())
            self.assertTrue(raw_a.startswith(b"\x89PNG\r\n\x1a\n"))
            self.assertGreater(len(raw_a), 500)

    def test_generate_unlicense_logo_is_deterministic_rgba_png(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            a = generate_ui_atlas.generate_unlicense_logo(Path(tmp) / "u1.png")
            b = generate_ui_atlas.generate_unlicense_logo(Path(tmp) / "u2.png")
            raw_a = a.read_bytes()
            self.assertEqual(raw_a, b.read_bytes())
            self.assertTrue(raw_a.startswith(b"\x89PNG\r\n\x1a\n"))
            self.assertGreater(len(raw_a), 300)

    def test_generate_app_icon_and_favicon_ico(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            icon, fav = generate_ui_atlas.generate_app_icon_and_favicon(
                Path(tmp) / "app_icon.png", Path(tmp) / "favicon.ico"
            )
            self.assertTrue(icon.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"))
            raw_ico = fav.read_bytes()
            # ICO header: reserved=0, type=1 (icon), count=3 (16, 32, 48)
            self.assertTrue(raw_ico.startswith(b"\x00\x00\x01\x00\x03\x00"))
            self.assertGreater(len(raw_ico), 500)


if __name__ == "__main__":
    unittest.main()
