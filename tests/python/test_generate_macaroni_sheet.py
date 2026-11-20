from __future__ import annotations

import struct
import tempfile
import unittest
from pathlib import Path

from scripts import generate_macaroni_sheet


class GenerateMacaroniSheetTests(unittest.TestCase):
    def test_generate_macaroni_sheet_is_deterministic_1024x1024_rgba(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            a = generate_macaroni_sheet.generate_macaroni_sheet(Path(tmp) / "m1.png")
            b = generate_macaroni_sheet.generate_macaroni_sheet(Path(tmp) / "m2.png")
            raw = a.read_bytes()
            self.assertEqual(raw, b.read_bytes())
            self.assertTrue(raw.startswith(b"\x89PNG\r\n\x1a\n"))
            w, h, depth, ctype = struct.unpack(">IIBB", raw[16:26])
            self.assertEqual((w, h, depth, ctype), (1024, 1024, 8, 6))


if __name__ == "__main__":
    unittest.main()
