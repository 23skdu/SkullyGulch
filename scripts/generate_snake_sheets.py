#!/usr/bin/env python3
"""Deterministic multi-pose animated sprite sheet generator for Sneklet and Snek.

Produces:
  - assets/sprites/enemies/sneklet_sheet.png (1024x768 RGBA, 4 cols x 3 rows of 256x256)
      Row 0: slither (undulating S-curve + flicking tongue)
      Row 1: coil    (tight rattle telegraph + raised hood)
      Row 2: strike  (forward fanged lunge + recoil)
  - assets/sprites/boss/snek_sheet.png (1024x768 RGBA, 4 cols x 3 rows of 256x256)
      Row 0: coil    (towering sway + embedded sheriff badges + rattling tail)
      Row 1: burrow  (crouched sand-churn hiss + flared hood)
      Row 2: strike  (colossal open-jaw fang lunge + recovery)
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

FRAME_SIZE = 256
COLS = 4
ROWS = 3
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

    def diamond(self, cx: float, cy: float, rx: float, ry: float, col: RGBA) -> None:
        x0 = max(0, int(cx - rx - 1))
        x1 = min(self.w - 1, int(cx + rx + 1))
        y0 = max(0, int(cy - ry - 1))
        y1 = min(self.h - 1, int(cy + ry + 1))
        for y in range(y0, y1 + 1):
            ny = abs(y - cy) / max(ry, 0.1)
            for x in range(x0, x1 + 1):
                nx = abs(x - cx) / max(rx, 0.1)
                if nx + ny <= 1.0:
                    self._blend(x, y, col)


def _draw_snake_frame(canvas: _Canvas, ox: int, oy: int, pose: str, frame: int, is_boss: bool) -> None:
    phase = frame * math.pi * 0.5
    scale = 1.24 if is_boss else 0.92

    # Desert diamondback palette
    scale_dark: RGBA = (52, 44, 30, 255)
    scale_mid: RGBA = (144, 102, 48, 255) if is_boss else (164, 118, 54, 255)
    scale_hi: RGBA = (212, 162, 82, 255)
    diamond_col: RGBA = (72, 46, 26, 255)
    belly: RGBA = (224, 206, 158, 255)
    rattle_col: RGBA = (196, 174, 128, 255)
    eye_col: RGBA = (255, 198, 42, 255) if not is_boss else (255, 124, 34, 255)
    fang_col: RGBA = (244, 238, 224, 255)
    tongue_col: RGBA = (206, 42, 46, 255)
    badge_silver: RGBA = (206, 214, 224, 255)
    badge_brass: RGBA = (214, 166, 72, 255)
    void: RGBA = (22, 18, 18, 255)

    cx = ox + 128.0
    base_y = oy + 188.0

    # Pose-driven body curve control points (from rattle tail to raised neck/head)
    lunge_x = 0.0
    head_y_off = 0.0
    jaw_open = 0.0
    rattle_shake = math.sin(phase * 2.0) * 5.0
    sand_burst = False

    if pose == "slither":
        wave = math.sin(phase) * 14.0
        spine = [
            (cx + 68 * scale, base_y - 6 + wave * 0.4),
            (cx + 38 * scale, base_y + 10 - wave * 0.5),
            (cx + 6 * scale, base_y - 10 + wave * 0.6),
            (cx - 28 * scale, base_y + 6 - wave * 0.4),
            (cx - 46 * scale, base_y - 34 * scale + math.cos(phase) * 5.0),
            (cx - 32 * scale, base_y - 64 * scale),
        ]
    elif pose == "burrow":
        sink = [0.0, 12.0, 18.0, 6.0][frame]
        sand_burst = frame in (1, 2)
        spine = [
            (cx + 64 * scale, base_y + 2 + sink * 0.4),
            (cx + 28 * scale, base_y + 14 + sink * 0.5),
            (cx - 26 * scale, base_y + 10 + sink * 0.5),
            (cx + 12 * scale, base_y - 24 * scale + sink),
            (cx - 20 * scale, base_y - 54 * scale + sink),
            (cx - 38 * scale, base_y - 70 * scale + sink),
        ]
        jaw_open = 6.0 if frame in (1, 2) else 2.0
    elif pose == "strike":
        lunge_x = [-10.0, -48.0, -56.0, -18.0][frame] * scale
        head_y_off = [-6.0, 14.0, 18.0, 2.0][frame] * scale
        jaw_open = [4.0, 15.0, 17.0, 5.0][frame]
        spine = [
            (cx + 62 * scale, base_y + 4),
            (cx + 28 * scale, base_y + 14),
            (cx - 18 * scale, base_y + 6),
            (cx + 14 * scale + lunge_x * 0.25, base_y - 28 * scale),
            (cx - 8 * scale + lunge_x * 0.65, base_y - 58 * scale + head_y_off * 0.5),
            (cx - 22 * scale + lunge_x, base_y - 66 * scale + head_y_off),
        ]
    else:  # "coil"
        sway = math.sin(phase) * 9.0
        bob = math.cos(phase) * 4.0
        jaw_open = 3.0 if frame in (1, 2) else 0.0
        spine = [
            (cx + 58 * scale, base_y - 18 * scale + rattle_shake),
            (cx + 42 * scale, base_y + 12),
            (cx - 34 * scale, base_y + 12),
            (cx + 24 * scale, base_y - 22 * scale),
            (cx - 16 * scale + sway * 0.5, base_y - 54 * scale + bob),
            (cx - 32 * scale + sway, base_y - 78 * scale + bob),
        ]

    # Sand churn cloud during burrow
    if sand_burst:
        for i in range(7):
            sx = cx - 44 + i * 15
            sy = base_y + 10 + (i % 2) * 6
            canvas.ellipse(sx, sy, 18, 10, (196, 158, 106, 175))

    # Draw tail rattle segments at spine[0]
    tx, ty = spine[0]
    for r_i in range(4):
        rx = tx + r_i * 6.5
        ry = ty - r_i * 5.0 + (rattle_shake * 0.4 if r_i > 1 else 0.0)
        canvas.ellipse(rx, ry, 5.5 - r_i * 0.6, 4.5 - r_i * 0.4, rattle_col)
        canvas.ellipse(rx, ry, 2.5, 2.0, scale_dark)

    # Draw thick overlapping coiled body segments with diamondback chevrons & belly
    for i in range(len(spine) - 1):
        x0, y0 = spine[i]
        x1, y1 = spine[i + 1]
        base_thick = (24.0 if is_boss else 16.0) * (0.72 + 0.36 * (i / max(1, len(spine) - 1)))
        canvas.line(x0, y0, x1, y1, base_thick + 5.0, scale_dark)
        canvas.line(x0, y0, x1, y1, base_thick, scale_mid)
        # Belly underside & dorsal diamond scales along each segment
        steps = 5
        for st in range(steps):
            t = st / float(steps)
            px = x0 + (x1 - x0) * t
            py = y0 + (y1 - y0) * t
            canvas.ellipse(px, py + base_thick * 0.28, base_thick * 0.36, base_thick * 0.18, belly)
            if st % 2 == 0:
                canvas.diamond(px, py - base_thick * 0.08, base_thick * 0.34, base_thick * 0.26, diamond_col)
                canvas.diamond(px, py - base_thick * 0.08, base_thick * 0.16, base_thick * 0.12, scale_hi)

    # Boss-only: embedded tarnished sheriff badges & brass spurs in Snek's hide
    if is_boss:
        bx, by = spine[2]
        canvas.circle(bx + 6, by - 4, 8.5, badge_silver)
        canvas.circle(bx + 6, by - 4, 3.5, badge_brass)
        bx2, by2 = spine[3]
        canvas.circle(bx2 - 4, by2 - 2, 7.5, badge_brass)
        canvas.circle(bx2 - 4, by2 - 2, 3.0, badge_silver)

    # Flared viper hood behind head
    hx, hy = spine[-1]
    hood_rx = (24.0 if is_boss else 16.0) + (4.0 if pose in ("coil", "strike") else 0.0)
    hood_ry = 18.0 if is_boss else 12.0
    canvas.ellipse(hx + 8, hy + 8, hood_rx, hood_ry, scale_dark)
    canvas.ellipse(hx + 8, hy + 8, hood_rx - 3, hood_ry - 3, scale_mid)
    canvas.ellipse(hx + 8, hy + 10, hood_rx * 0.55, hood_ry * 0.55, belly)

    # Sculpted triangular viper head (facing left toward Skully)
    head_rx = 22.0 if is_boss else 15.0
    head_ry = 14.0 if is_boss else 10.0
    # Lower jaw
    canvas.ellipse(hx - 6, hy + 4 + jaw_open * 0.65, head_rx * 0.85, head_ry * 0.55, scale_dark)
    if jaw_open > 2.0:
        canvas.ellipse(hx - 8, hy + 2 + jaw_open * 0.35, head_rx * 0.72, jaw_open * 0.55, (148, 38, 44, 255))
    # Upper cranium & snout
    canvas.ellipse(hx - 2, hy - 3, head_rx, head_ry, scale_dark)
    canvas.ellipse(hx - 3, hy - 4, head_rx - 2.5, head_ry - 2.5, scale_mid)
    canvas.diamond(hx + 2, hy - 6, head_rx * 0.45, head_ry * 0.4, scale_hi)

    # Curved ivory fangs when mouth is open
    if jaw_open > 1.5:
        canvas.line(hx - head_rx * 0.55, hy + 2, hx - head_rx * 0.65, hy + 5 + jaw_open * 0.7, 3.2, fang_col)
        canvas.line(hx - head_rx * 0.25, hy + 2, hx - head_rx * 0.32, hy + 4 + jaw_open * 0.6, 2.8, fang_col)

    # Fierce amber/orange eye with vertical slit pupil + brow ridge
    ex = hx - head_rx * 0.28
    ey = hy - head_ry * 0.32
    canvas.ellipse(ex, ey, 6.2 if is_boss else 4.6, 5.2 if is_boss else 4.0, eye_col)
    canvas.ellipse(ex - 0.5, ey, 1.8, 4.4 if is_boss else 3.4, void)
    canvas.line(ex - 6, ey - 5, ex + 7, ey - 2, 3.0, scale_dark)

    # Flicking forked crimson tongue
    if frame in (1, 2) or pose == "strike":
        t_len = 24.0 if is_boss else 17.0
        tx0 = hx - head_rx * 0.9
        ty0 = hy + 2 + jaw_open * 0.25
        tx1 = tx0 - t_len
        ty1 = ty0 + math.sin(phase) * 4.0
        canvas.line(tx0, ty0, tx1, ty1, 2.6, tongue_col)
        canvas.line(tx1, ty1, tx1 - 7, ty1 - 5, 2.0, tongue_col)
        canvas.line(tx1, ty1, tx1 - 7, ty1 + 5, 2.0, tongue_col)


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


def generate_snake_sheets(root: Path) -> tuple[Path, Path]:
    sneklet_canvas = _Canvas(SHEET_W, SHEET_H)
    for row, pose in enumerate(("slither", "coil", "strike")):
        for col in range(COLS):
            _draw_snake_frame(sneklet_canvas, col * FRAME_SIZE, row * FRAME_SIZE, pose, col, False)
    sneklet_path = root / "assets" / "sprites" / "enemies" / "sneklet_sheet.png"
    _write_png(sneklet_path, sneklet_canvas)

    snek_canvas = _Canvas(SHEET_W, SHEET_H)
    for row, pose in enumerate(("coil", "burrow", "strike")):
        for col in range(COLS):
            _draw_snake_frame(snek_canvas, col * FRAME_SIZE, row * FRAME_SIZE, pose, col, True)
    snek_path = root / "assets" / "sprites" / "boss" / "snek_sheet.png"
    _write_png(snek_path, snek_canvas)
    return sneklet_path, snek_path


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    sneklet_path, snek_path = generate_snake_sheets(root)
    print(
        f"generate_snake_sheets: wrote {sneklet_path.relative_to(root)} and {snek_path.relative_to(root)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
