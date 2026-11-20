from __future__ import annotations

import struct
import tempfile
import unittest
from pathlib import Path

from scripts import generate_snake_sheets


class GenerateSnakeSheetsTests(unittest.TestCase):
    def test_generate_snake_sheets_writes_both_1024x768_rgba_pngs(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            sneklet_a, snek_a = generate_snake_sheets.generate_snake_sheets(root)
            sneklet_bytes = sneklet_a.read_bytes()
            snek_bytes = snek_a.read_bytes()
            self.assertNotEqual(sneklet_bytes, snek_bytes)
            for raw in (sneklet_bytes, snek_bytes):
                self.assertTrue(raw.startswith(b"\x89PNG\r\n\x1a\n"))
                w, h, depth, ctype = struct.unpack(">IIBB", raw[16:26])
                self.assertEqual((w, h, depth, ctype), (1024, 768, 8, 6))


if __name__ == "__main__":
    unittest.main()
