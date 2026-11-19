#!/usr/bin/env python3
"""Scan for GDScript files that are not referenced anywhere in the project.

A script counts as referenced when its filename or class name appears in
project.godot, a scene, a test, another script, or docs/design.md.
"""

from __future__ import annotations

import os
import re
import sys
from pathlib import Path

TEXT_SUFFIXES = {".gd", ".tscn", ".tres", ".md", ".json", ".godot"}
IGNORED_PARENTS = {"addons", ".godot", "venv", "build"}


def collect_text(root: Path, exclude: Path | None = None) -> str:
    chunks: list[str] = []
    for path in root.rglob("*"):
        if not path.is_file() or path.suffix not in TEXT_SUFFIXES:
            continue
        if exclude is not None and path.resolve() == exclude.resolve():
            continue
        if any(part in IGNORED_PARENTS for part in path.relative_to(root).parts):
            continue
        try:
            chunks.append(path.read_text(encoding="utf-8"))
        except (UnicodeDecodeError, OSError):
            continue
    return "\n".join(chunks)


def main(argv: list[str] | None = None) -> int:
    root = Path(os.environ.get("PROJECT_ROOT", Path.cwd())).resolve()
    scripts_dir = root / "scripts"
    scripts = sorted(scripts_dir.rglob("*.gd")) if scripts_dir.is_dir() else []
    if any(part in IGNORED_PARENTS for part in scripts_dir.relative_to(root).parts):
        scripts = []
    dead: list[str] = []
    for script in scripts:
        stem = script.stem
        class_match = re.search(r"^class_name\s+([A-Za-z_][A-Za-z0-9_]*)", script.read_text(encoding="utf-8"), re.MULTILINE)
        names = {stem, class_match.group(1)} if class_match else {stem}
        haystack = collect_text(root, exclude=script)
        if not any(re.search(rf"\b{re.escape(name)}\b", haystack) for name in names):
            dead.append(str(script.relative_to(root)))
    if dead:
        print("check_deadcode: unreferenced scripts:", file=sys.stderr)
        for name in dead:
            print(f"  - {name}", file=sys.stderr)
        return 1
    print(f"check_deadcode: {len(scripts)} scripts referenced")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
