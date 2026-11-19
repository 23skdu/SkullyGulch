#!/usr/bin/env python3
"""Validate sprite assets listed in assets/sprites/manifest.json.

Uses only the Python standard library so CI needs no image dependencies.
PNG headers are inspected directly: dimensions, alpha channel, and a basic
non-empty file check are enough to catch broken or opaque exports.
"""

from __future__ import annotations

import json
import os
import struct
import sys
from pathlib import Path

PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
MIN_SIZE_BYTES = 20 * 1024
MIN_DIMENSION = 512
ALPHA_COLOR_TYPES = {4, 6}


def read_png_header(path: Path) -> tuple[int, int, int]:
    """Return (width, height, color_type) from a PNG IHDR chunk."""
    with path.open("rb") as handle:
        data = handle.read(64)
    if not data.startswith(PNG_SIGNATURE):
        raise ValueError("not a PNG file")
    if len(data) < 33 or data[12:16] != b"IHDR":
        raise ValueError("missing PNG IHDR chunk")
    width, height = struct.unpack(">II", data[16:24])
    color_type = data[25]
    return width, height, color_type


def has_transparency(path: Path) -> bool:
    """True when the PNG carries an alpha channel or a tRNS chunk."""
    try:
        _width, _height, color_type = read_png_header(path)
    except ValueError:
        return False
    if color_type in ALPHA_COLOR_TYPES:
        return True
    with path.open("rb") as handle:
        return b"tRNS" in handle.read()


def validate_manifest(root: Path, manifest: dict) -> tuple[list[str], list[str]]:
    """Return (errors, pending) for one manifest."""
    errors: list[str] = []
    pending: list[str] = []
    for entry in manifest.get("assets", []):
        asset_id = entry.get("id", "<missing-id>")
        relative = entry.get("path", "")
        status = entry.get("status", "ready")
        if not relative:
            errors.append(f"{asset_id}: empty path")
            continue
        path = root / relative
        if not path.is_file():
            if status == "pending":
                pending.append(asset_id)
            else:
                errors.append(f"{asset_id}: missing file {relative}")
            continue
        if path.stat().st_size < MIN_SIZE_BYTES:
            errors.append(f"{asset_id}: file smaller than {MIN_SIZE_BYTES} bytes")
        try:
            width, height, _color_type = read_png_header(path)
        except ValueError as exc:
            errors.append(f"{asset_id}: {exc}")
            continue
        expected_width = int(entry.get("expected_width", MIN_DIMENSION))
        expected_height = int(entry.get("expected_height", MIN_DIMENSION))
        if width < max(MIN_DIMENSION, expected_width):
            errors.append(f"{asset_id}: width {width} < {expected_width}")
        if height < max(MIN_DIMENSION, expected_height):
            errors.append(f"{asset_id}: height {height} < {expected_height}")
        if entry.get("requires_alpha", True) and not has_transparency(path):
            errors.append(f"{asset_id}: missing alpha channel")
    return errors, pending


def main(argv: list[str] | None = None) -> int:
    root = Path(os.environ.get("PROJECT_ROOT", Path.cwd())).resolve()
    manifest_path = root / "assets" / "sprites" / "manifest.json"
    if not manifest_path.is_file():
        print(f"check_assets: manifest not found at {manifest_path}", file=sys.stderr)
        return 1
    with manifest_path.open("r", encoding="utf-8") as handle:
        manifest = json.load(handle)
    errors, pending = validate_manifest(root, manifest)
    total = len(manifest.get("assets", []))
    print(f"check_assets: {total - len(errors) - len(pending)}/{total} assets validated")
    if pending:
        print("check_assets: pending art (generation blocked by provider credits):")
        for asset_id in pending:
            print(f"  - {asset_id}")
    if errors:
        print("check_assets: errors:", file=sys.stderr)
        for error in errors:
            print(f"  - {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
