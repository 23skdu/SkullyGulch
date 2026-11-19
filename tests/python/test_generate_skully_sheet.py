from __future__ import annotations

import struct
import tempfile
import unittest
from pathlib import Path

from scripts import generate_skully_sheet


class GenerateSkullySheetTests(unittest.TestCase):
    def test_generate_skully_sheet_is_deterministic_1024x1024_rgba(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            a = generate_skully_sheet.generate_skully_sheet(Path(tmp) / "a.png")
            b = generate_skully_sheet.generate_skully_sheet(Path(tmp) / "b.png")
            raw = a.read_bytes()
            self.assertEqual(raw, b.read_bytes())
            self.assertTrue(raw.startswith(b"\x89PNG\r\n\x1a\n"))
            width, height, bit_depth, color_type = struct.unpack(">IIBB", raw[16:26])
            self.assertEqual(width, 1024)
            self.assertEqual(height, 1024)
            self.assertEqual(bit_depth, 8)
            self.assertEqual(color_type, 6)


if __name__ == "__main__":
    unittest.main()
