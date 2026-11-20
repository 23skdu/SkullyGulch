from __future__ import annotations

import tempfile
import unittest
import wave
from pathlib import Path

from scripts import generate_audio


class GenerateAudioTests(unittest.TestCase):
    def test_generate_all_writes_valid_deterministic_wavs(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_a = Path(tmp) / "a"
            out_b = Path(tmp) / "b"
            files_a = generate_audio.generate_all(out_a)
            files_b = generate_audio.generate_all(out_b)
            self.assertEqual(len(files_a), 34)
            self.assertEqual(len(files_b), 34)
            for path_a, path_b in zip(files_a, files_b):
                self.assertEqual(path_a.read_bytes(), path_b.read_bytes())
                with wave.open(str(path_a), "rb") as wav:
                    self.assertEqual(wav.getnchannels(), 1)
                    self.assertEqual(wav.getsampwidth(), 2)
                    self.assertEqual(wav.getframerate(), generate_audio.SAMPLE_RATE)
                    self.assertGreater(wav.getnframes(), 0)


if __name__ == "__main__":
    unittest.main()

