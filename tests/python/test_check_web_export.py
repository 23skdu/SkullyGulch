from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from scripts import check_web_export


class CheckWebExportTests(unittest.TestCase):
    def test_valid_web_export_passes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "project.godot").write_text(
                '[rendering]\nrenderer/rendering_method.web="gl_compatibility"\n',
                encoding="utf-8",
            )
            web_dir = root / "build" / "web"
            web_dir.mkdir(parents=True)
            for name in check_web_export.REQUIRED_WEB_FILES:
                content = (
                    '<head><script src="coi-serviceworker.js"></script></head>'
                    if name == "index.html"
                    else "stub"
                )
                (web_dir / name).write_text(content, encoding="utf-8")
            self.assertEqual(check_web_export.validate_web_export(root, web_dir), [])

    def test_missing_coi_or_artifacts_fails(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "project.godot").write_text("[rendering]\n", encoding="utf-8")
            web_dir = root / "build" / "web"
            web_dir.mkdir(parents=True)
            (web_dir / "index.html").write_text("<head></head>", encoding="utf-8")
            errors = check_web_export.validate_web_export(root, web_dir)
            self.assertTrue(any("gl_compatibility" in e for e in errors))
            self.assertTrue(any("coi-serviceworker.js" in e for e in errors))
            self.assertTrue(any("index.wasm" in e for e in errors))


if __name__ == "__main__":
    unittest.main()

