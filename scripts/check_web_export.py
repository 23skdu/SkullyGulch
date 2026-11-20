#!/usr/bin/env python3
"""Smoke-check the exported Web build and Compatibility SDR configuration."""

from __future__ import annotations

import sys
from pathlib import Path

REQUIRED_WEB_FILES = (
    "index.html",
    "index.js",
    "index.pck",
    "index.wasm",
    "coi-serviceworker.js",
    "favicon.ico",
)


def validate_web_export(project_root: Path, web_dir: Path) -> list[str]:
    errors: list[str] = []
    project_godot = project_root / "project.godot"
    if not project_godot.is_file():
        errors.append("missing project.godot")
    else:
        cfg = project_godot.read_text(encoding="utf-8")
        if 'renderer/rendering_method.web="gl_compatibility"' not in cfg:
            errors.append('project.godot must set renderer/rendering_method.web="gl_compatibility"')

    for name in REQUIRED_WEB_FILES:
        target = web_dir / name
        if not target.is_file() or target.stat().st_size == 0:
            errors.append(f"missing or empty web artifact: {name}")

    index_html = web_dir / "index.html"
    if index_html.is_file():
        html = index_html.read_text(encoding="utf-8", errors="replace")
        if "coi-serviceworker.js" not in html:
            errors.append("index.html does not reference coi-serviceworker.js")

    return errors


def main(argv: list[str] | None = None) -> int:
    root = Path.cwd().resolve()
    web_dir = Path(argv[0]).resolve() if argv else (root / "build" / "web")
    errors = validate_web_export(root, web_dir)
    if errors:
        for err in errors:
            print(f"check_web_export: ERROR: {err}", file=sys.stderr)
        return 1
    print(f"check_web_export: OK ({len(REQUIRED_WEB_FILES)} artifacts + COI + gl_compatibility verified)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

