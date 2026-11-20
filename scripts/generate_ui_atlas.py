#!/usr/bin/env python3
"""Deterministic, stdlib-only generator for the Gothic brass-and-wood UI nine-patch atlas."""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

ATLAS_SIZE = 256


def _png_chunk(chunk_type: bytes, data: bytes) -> bytes:
    crc = zlib.crc32(chunk_type + data) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + chunk_type + data + struct.pack(">I", crc)


def _write_rgba_png(path: Path, width: int, height: int, pixels: bytearray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)  # filter type 0 (None)
        start = y * stride
        raw.extend(pixels[start : start + stride])
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    data = (
        b"\x89PNG\r\n\x1a\n"
        + _png_chunk(b"IHDR", ihdr)
        + _png_chunk(b"IDAT", zlib.compress(bytes(raw), level=6))
        + _png_chunk(b"IEND", b"")
    )
    path.write_bytes(data)


def generate_hud_frame_atlas(output_path: Path) -> Path:
    size = ATLAS_SIZE
    pixels = bytearray(size * size * 4)
    border = 20
    inner_trim = 24
    rivets = ((12, 12), (size - 13, 12), (12, size - 13), (size - 13, size - 13))

    for y in range(size):
        for x in range(size):
            edge = min(x, y, size - 1 - x, size - 1 - y)
            if edge < 4:
                # Outer dark wrought-iron rim
                r, g, b, a = 32, 22, 18, 255
            elif edge < border:
                # Beveled tarnished brass frame with subtle upper-left sheen
                sheen = 18 if (x + y) < size else -14
                r = max(0, min(255, 178 + sheen))
                g = max(0, min(255, 132 + sheen))
                b = max(0, min(255, 68 + sheen // 2))
                a = 255
            elif edge < inner_trim:
                # Recessed shadow bevel
                r, g, b, a = 54, 38, 28, 255
            else:
                # Charcoal parchment center with fine vertical grain
                grain = ((x * 13 + y * 7) % 9) - 4
                r = max(0, min(255, 22 + grain))
                g = max(0, min(255, 18 + grain))
                b = max(0, min(255, 21 + grain))
                a = 235

            for rx, ry in rivets:
                dx = x - rx
                dy = y - ry
                d2 = dx * dx + dy * dy
                if d2 <= 25:
                    hi = 30 if (dx + dy) < 0 else -18
                    r = max(0, min(255, 215 + hi))
                    g = max(0, min(255, 172 + hi))
                    b = max(0, min(255, 92 + hi // 2))
                    a = 255

            idx = (y * size + x) * 4
            pixels[idx] = r
            pixels[idx + 1] = g
            pixels[idx + 2] = b
            pixels[idx + 3] = a

    _write_rgba_png(output_path, size, size, pixels)
    return output_path


def generate_unlicense_logo(output_path: Path) -> Path:
    """Generate a crisp 128x128 RGBA public-domain / Unlicense crossed-C badge."""
    import math

    size = 128
    pixels = bytearray(size * size * 4)
    cx = cy = 63.5
    outer_r = 56.0
    inner_r = 45.0
    c_outer = 32.0
    c_inner = 21.0

    for y in range(size):
        for x in range(size):
            dx = x - cx
            dy = y - cy
            dist = math.hypot(dx, dy)
            angle = math.atan2(dy, dx)
            r = g = b = a = 0

            # Outer ring
            if inner_r <= dist <= outer_r:
                r, g, b, a = 236, 214, 170, 255
            # Inner dark translucent backing
            elif dist < inner_r:
                r, g, b, a = 24, 18, 20, 175
                # "C" letter arc (open on the right: -0.58..0.58 rad)
                if c_inner <= dist <= c_outer and not (-0.58 <= angle <= 0.58):
                    r, g, b, a = 236, 214, 170, 255

            # Diagonal strike-through slash (top-left to bottom-right)
            if dist <= outer_r - 2.0:
                perp = abs(dx - dy) / math.sqrt(2.0)
                if perp <= 5.5:
                    r, g, b, a = 236, 214, 170, 255

            idx = (y * size + x) * 4
            pixels[idx] = r
            pixels[idx + 1] = g
            pixels[idx + 2] = b
            pixels[idx + 3] = a

    _write_rgba_png(output_path, size, size, pixels)
    return output_path


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    out = generate_hud_frame_atlas(root / "assets" / "sprites" / "ui" / "hud_frame_atlas.png")
    logo = generate_unlicense_logo(root / "assets" / "sprites" / "ui" / "unlicense_logo.png")
    print(f"generate_ui_atlas: wrote {out.relative_to(root)} and {logo.relative_to(root)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
