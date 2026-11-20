#!/usr/bin/env python3
"""Deterministic 4x4 animated sprite sheet generator for Macaroni the black tabby.

Produces assets/sprites/sidekicks/macaroni_sheet.png (1024x1024 RGBA):
  Row 0: idle       (sitting, swishing tail, blinking amber eyes)
  Row 1: trot       (4-step prancing walk cycle + fluttering red bandana)
  Row 2: meow       (head tilted up, open mouth calling out)
  Row 3: pounce_eat (pouncing leap + chomping a desert mouse + happy lick)
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

FRAME_SIZE = 256
COLS = 4
ROWS = 4
SHEET_W = FRAME_SIZE * COLS
SHEET_H = FRAME_SIZE * ROWS

RGBA = tuple[int, int, int, int]


class _Canvas:
    def __init__(self, width: int, height: int) -> None:
        self.w = width
        self.h = height
        self.buf = bytearray(width * height * 4)

    def _blend(self, x: int, y: int, col: RGBA) -> None:
        if x < 0 or y < 0 or x >= self.w or y >= self.h or col[3] == 0:
            return
        idx = (y * self.w + x) * 4
        sa = col[3] / 255.0
        da = self.buf[idx + 3] / 255.0
        oa = sa + da * (1.0 - sa)
        if oa <= 0.0:
            return
        self.buf[idx] = int((col[0] * sa + self.buf[idx] * da * (1.0 - sa)) / oa)
        self.buf[idx + 1] = int((col[1] * sa + self.buf[idx + 1] * da * (1.0 - sa)) / oa)
        self.buf[idx + 2] = int((col[2] * sa + self.buf[idx + 2] * da * (1.0 - sa)) / oa)
        self.buf[idx + 3] = int(oa * 255.0)

    def circle(self, cx: float, cy: float, r: float, col: RGBA) -> None:
        x0 = max(0, int(cx - r - 1))
        x1 = min(self.w - 1, int(cx + r + 1))
        y0 = max(0, int(cy - r - 1))
        y1 = min(self.h - 1, int(cy + r + 1))
        r2 = r * r
        for y in range(y0, y1 + 1):
            dy = y - cy
            for x in range(x0, x1 + 1):
                dx = x - cx
                if dx * dx + dy * dy <= r2:
                    self._blend(x, y, col)

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, col: RGBA) -> None:
        x0 = max(0, int(cx - rx - 1))
        x1 = min(self.w - 1, int(cx + rx + 1))
        y0 = max(0, int(cy - ry - 1))
        y1 = min(self.h - 1, int(cy + ry + 1))
        for y in range(y0, y1 + 1):
            ny = (y - cy) / max(ry, 0.1)
            for x in range(x0, x1 + 1):
                nx = (x - cx) / max(rx, 0.1)
                if nx * nx + ny * ny <= 1.0:
                    self._blend(x, y, col)

    def line(self, x0: float, y0: float, x1: float, y1: float, thickness: float, col: RGBA) -> None:
        dist = max(1, int(math.hypot(x1 - x0, y1 - y0)))
        r = max(1.0, thickness * 0.5)
        for i in range(dist + 1):
            t = i / dist
            self.circle(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r, col)


def _draw_macaroni_frame(canvas: _Canvas, ox: int, oy: int, anim: str, frame: int) -> None:
    phase = frame * math.pi * 0.5
    fur_dark: RGBA = (30, 28, 34, 255)
    fur_mid: RGBA = (52, 48, 56, 255)
    stripe: RGBA = (20, 18, 24, 255)
    pink: RGBA = (212, 132, 138, 255)
    eye_amber: RGBA = (244, 184, 52, 255)
    bandana: RGBA = (178, 52, 44, 255)
    brass: RGBA = (218, 172, 78, 255)
    void: RGBA = (16, 14, 18, 255)

    cx = ox + 124.0
    cy = oy + 158.0

    bob = 0.0
    lunge = 0.0
    tail_sway = math.sin(phase) * 14.0
    mouth_open = False
    show_mouse = False

    if anim == "trot":
        bob = -abs(math.sin(phase)) * 8.0
    elif anim == "meow":
        bob = -3.0 if frame in (1, 2) else 0.0
        mouth_open = frame in (1, 2)
    elif anim == "pounce_eat":
        lunge = [-6.0, 24.0, 14.0, 4.0][frame]
        bob = [4.0, -18.0, 2.0, 0.0][frame]
        mouth_open = frame in (1, 2)
        show_mouse = frame in (0, 1, 2)

    bx = cx + lunge
    by = cy + bob

    # Curved black tabby tail
    canvas.line(bx - 34, by + 4, bx - 64, by - 14 + tail_sway * 0.5, 11, fur_dark)
    canvas.line(bx - 64, by - 14 + tail_sway * 0.5, bx - 54, by - 48 + tail_sway, 9, fur_mid)

    # Legs (trotting or pouncing or sitting)
    if anim == "trot":
        step = math.sin(phase) * 16.0
        canvas.line(bx - 24, by + 16, bx - 24 - step, by + 46, 10, fur_dark)
        canvas.line(bx - 10, by + 16, bx - 10 + step, by + 46, 10, fur_mid)
        canvas.line(bx + 14, by + 16, bx + 14 + step, by + 46, 10, fur_dark)
        canvas.line(bx + 26, by + 16, bx + 26 - step, by + 46, 10, fur_mid)
    elif anim == "pounce_eat" and frame == 1:
        canvas.line(bx - 28, by + 12, bx - 48, by + 34, 10, fur_dark)
        canvas.line(bx + 24, by + 8, bx + 52, by + 26, 10, fur_mid)
    else:
        canvas.line(bx - 22, by + 18, bx - 22, by + 44, 11, fur_dark)
        canvas.line(bx + 18, by + 18, bx + 22, by + 44, 10, fur_mid)
        canvas.ellipse(bx - 20, by + 46, 10, 5, fur_mid)
        canvas.ellipse(bx + 22, by + 46, 10, 5, fur_mid)

    # Torso + tabby flank stripes
    canvas.ellipse(bx, by + 2, 42, 26, fur_dark)
    canvas.ellipse(bx + 4, by - 2, 34, 20, fur_mid)
    for sx in (-16, -2, 12):
        canvas.line(bx + sx, by - 18, bx + sx - 4, by + 10, 4, stripe)

    # Dusty red bandana + brass tag
    canvas.ellipse(bx + 26, by - 10, 17, 11, bandana)
    canvas.line(bx + 14, by - 6, bx + 24, by + 14, 10, bandana)
    canvas.circle(bx + 26, by + 8, 4.5, brass)

    # Head & pointed ears
    hx = bx + 34
    hy = by - 30 - (4.0 if anim == "meow" and frame in (1, 2) else 0.0)
    canvas.line(hx - 14, hy - 14, hx - 20, hy - 38, 9, fur_dark)
    canvas.line(hx + 8, hy - 14, hx + 16, hy - 38, 9, fur_dark)
    canvas.circle(hx - 16, hy - 26, 3.5, pink)
    canvas.circle(hx + 12, hy - 26, 3.5, pink)
    canvas.ellipse(hx, hy, 25, 22, fur_dark)
    canvas.ellipse(hx + 2, hy + 2, 19, 16, fur_mid)

    # Amber eyes (blink on idle frame 3)
    if anim == "idle" and frame == 3:
        canvas.line(hx - 11, hy - 3, hx - 3, hy - 3, 2.5, eye_amber)
        canvas.line(hx + 7, hy - 3, hx + 15, hy - 3, 2.5, eye_amber)
    else:
        for ex in (hx - 6, hx + 10):
            canvas.ellipse(ex, hy - 3, 5.5, 4.8, eye_amber)
            canvas.ellipse(ex, hy - 3, 1.8, 4.2, void)

    # Pink nose & open mouth when meowing or chomping
    canvas.circle(hx + 4, hy + 5, 3.0, pink)
    if mouth_open:
        canvas.ellipse(hx + 4, hy + 13, 6.5, 5.0, (170, 52, 62, 255))

    # Little desert mouse being caught & eaten during pounce_eat!
    if show_mouse:
        mx = hx + (26.0 if frame == 0 else (10.0 if frame == 1 else 6.0))
        my = oy + 196.0 if frame == 0 else hy + 14.0
        canvas.ellipse(mx, my, 11, 7, (176, 146, 112, 255))
        canvas.line(mx + 9, my + 2, mx + 24, my + 5, 2.5, pink)


def _png_chunk(chunk_type: bytes, data: bytes) -> bytes:
    crc = zlib.crc32(chunk_type + data) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + chunk_type + data + struct.pack(">I", crc)


def _write_png(path: Path, canvas: _Canvas) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = bytearray()
    stride = canvas.w * 4
    for y in range(canvas.h):
        raw.append(0)
        start = y * stride
        raw.extend(canvas.buf[start : start + stride])
    ihdr = struct.pack(">IIBBBBB", canvas.w, canvas.h, 8, 6, 0, 0, 0)
    payload = (
        b"\x89PNG\r\n\x1a\n"
        + _png_chunk(b"IHDR", ihdr)
        + _png_chunk(b"IDAT", zlib.compress(bytes(raw), level=6))
        + _png_chunk(b"IEND", b"")
    )
    path.write_bytes(payload)


def generate_macaroni_sheet(output_path: Path) -> Path:
    canvas = _Canvas(SHEET_W, SHEET_H)
    for row, anim in enumerate(("idle", "trot", "meow", "pounce_eat")):
        for col in range(COLS):
            _draw_macaroni_frame(canvas, col * FRAME_SIZE, row * FRAME_SIZE, anim, col)
    _write_png(output_path, canvas)
    return output_path


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    out = generate_macaroni_sheet(root / "assets" / "sprites" / "sidekicks" / "macaroni_sheet.png")
    print(f"generate_macaroni_sheet: wrote {out.relative_to(root)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
