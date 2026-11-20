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


def _encode_rgba_png_bytes(width: int, height: int, pixels: bytearray) -> bytes:
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        start = y * stride
        raw.extend(pixels[start : start + stride])
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + _png_chunk(b"IHDR", ihdr)
        + _png_chunk(b"IDAT", zlib.compress(bytes(raw), level=6))
        + _png_chunk(b"IEND", b"")
    )


def _render_skully_icon_rgba(size: int) -> bytearray:
    """Render a bold, readable Skully Gulch skull-and-hat icon at any square size."""
    import math

    pixels = bytearray(size * size * 4)
    s = float(size)

    def blend(px: int, py: int, col: tuple[int, int, int, int]) -> None:
        if px < 0 or py < 0 or px >= size or py >= size or col[3] == 0:
            return
        idx = (py * size + px) * 4
        sa = col[3] / 255.0
        da = pixels[idx + 3] / 255.0
        oa = sa + da * (1.0 - sa)
        if oa <= 0.0:
            return
        pixels[idx] = int((col[0] * sa + pixels[idx] * da * (1.0 - sa)) / oa)
        pixels[idx + 1] = int((col[1] * sa + pixels[idx + 1] * da * (1.0 - sa)) / oa)
        pixels[idx + 2] = int((col[2] * sa + pixels[idx + 2] * da * (1.0 - sa)) / oa)
        pixels[idx + 3] = int(oa * 255.0)

    def ellipse(cx: float, cy: float, rx: float, ry: float, col: tuple[int, int, int, int]) -> None:
        x0 = max(0, int((cx - rx) * s) - 1)
        x1 = min(size - 1, int((cx + rx) * s) + 1)
        y0 = max(0, int((cy - ry) * s) - 1)
        y1 = min(size - 1, int((cy + ry) * s) + 1)
        for y in range(y0, y1 + 1):
            ny = ((y + 0.5) / s - cy) / max(ry, 1e-4)
            for x in range(x0, x1 + 1):
                nx = ((x + 0.5) / s - cx) / max(rx, 1e-4)
                if nx * nx + ny * ny <= 1.0:
                    blend(x, y, col)

    def rect(x: float, y: float, w: float, h: float, col: tuple[int, int, int, int]) -> None:
        x0 = max(0, int(x * s))
        x1 = min(size - 1, int((x + w) * s))
        y0 = max(0, int(y * s))
        y1 = min(size - 1, int((y + h) * s))
        for py in range(y0, y1 + 1):
            for px in range(x0, x1 + 1):
                blend(px, py, col)

    # Warm desert sunset circular badge with dark brass rim
    ellipse(0.5, 0.5, 0.48, 0.48, (54, 34, 24, 255))
    ellipse(0.5, 0.5, 0.44, 0.44, (198, 102, 48, 255))
    ellipse(0.5, 0.54, 0.36, 0.34, (238, 162, 74, 255))

    # Ivory skull cranium + jaw
    ellipse(0.5, 0.58, 0.23, 0.22, (236, 224, 198, 255))
    rect(0.38, 0.69, 0.24, 0.14, (214, 200, 174, 255))
    # Eye sockets + nose
    ellipse(0.42, 0.57, 0.06, 0.06, (26, 20, 22, 255))
    ellipse(0.58, 0.57, 0.06, 0.06, (26, 20, 22, 255))
    ellipse(0.50, 0.66, 0.032, 0.04, (26, 20, 22, 255))
    # Teeth notches
    for tx in (0.43, 0.50, 0.57):
        rect(tx - 0.012, 0.74, 0.024, 0.08, (46, 36, 32, 255))

    # Skully's black wide-brim cavalry hat + brass band
    ellipse(0.5, 0.38, 0.40, 0.085, (28, 24, 26, 255))
    rect(0.29, 0.16, 0.42, 0.22, (28, 24, 26, 255))
    rect(0.29, 0.32, 0.42, 0.055, (214, 164, 72, 255))

    return pixels


def generate_app_icon_and_favicon(icon_png_path: Path, favicon_ico_path: Path) -> tuple[Path, Path]:
    """Write 256x256 app_icon.png and multi-size (16/32/48) favicon.ico."""
    icon_png_path.parent.mkdir(parents=True, exist_ok=True)
    icon_png_path.write_bytes(_encode_rgba_png_bytes(256, 256, _render_skully_icon_rgba(256)))

    sizes = (16, 32, 48)
    png_blobs = [_encode_rgba_png_bytes(sz, sz, _render_skully_icon_rgba(sz)) for sz in sizes]
    header = struct.pack("<HHH", 0, 1, len(sizes))
    offset = 6 + 16 * len(sizes)
    entries = bytearray()
    for sz, blob in zip(sizes, png_blobs):
        entries.extend(
            struct.pack("<BBBBHHII", sz, sz, 0, 0, 1, 32, len(blob), offset)
        )
        offset += len(blob)
    favicon_ico_path.parent.mkdir(parents=True, exist_ok=True)
    favicon_ico_path.write_bytes(header + bytes(entries) + b"".join(png_blobs))
    return icon_png_path, favicon_ico_path


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    out = generate_hud_frame_atlas(root / "assets" / "sprites" / "ui" / "hud_frame_atlas.png")
    logo = generate_unlicense_logo(root / "assets" / "sprites" / "ui" / "unlicense_logo.png")
    icon, fav = generate_app_icon_and_favicon(
        root / "assets" / "sprites" / "ui" / "app_icon.png",
        root / "assets" / "web" / "favicon.ico",
    )
    print(
        f"generate_ui_atlas: wrote {out.relative_to(root)}, {logo.relative_to(root)}, "
        f"{icon.relative_to(root)}, {fav.relative_to(root)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
