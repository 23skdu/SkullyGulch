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


if __name__ == "__main__":
    unittest.main()
