#!/usr/bin/env python3
"""Deterministic 4x4 animated sprite sheet generator for Skully Gulch.

Produces assets/sprites/characters/skully_gulch_sheet.png (1024x1024 RGBA):
  Row 0 (y=0..255):   idle   (4 frames - standing breathing & coat sway)
  Row 1 (y=256..511): walk   (4 frames - striding legs & duster motion)
  Row 2 (y=512..767): shoot  (4 frames - quick-draw, muzzle flash, recoil)
  Row 3 (y=768..1023): reload (4 frames - open cylinder, brass shells, snap shut)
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

    def rect(self, x: float, y: float, w: float, h: float, col: RGBA) -> None:
        x0 = max(0, int(x))
        x1 = min(self.w - 1, int(x + w))
        y0 = max(0, int(y))
        y1 = min(self.h - 1, int(y + h))
        for py in range(y0, y1 + 1):
            for px in range(x0, x1 + 1):
                self._blend(px, py, col)

    def line(self, x0: float, y0: float, x1: float, y1: float, thickness: float, col: RGBA) -> None:
        dist = max(1, int(math.hypot(x1 - x0, y1 - y0)))
        r = max(1.0, thickness * 0.5)
        for i in range(dist + 1):
            t = i / dist
            self.circle(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r, col)


def _draw_skully_frame(canvas: _Canvas, ox: int, oy: int, anim: str, frame: int) -> None:
    cx = ox + 122.0
    cy = oy + 128.0

    # Palette (bone, charcoal duster, brass filigree, silver star, warm muzzle flash)
    hat_dark: RGBA = (30, 26, 28, 255)
    hat_band: RGBA = (176, 128, 62, 255)
    bone: RGBA = (232, 222, 198, 255)
    bone_shade: RGBA = (182, 168, 144, 255)
    socket: RGBA = (24, 20, 22, 255)
    duster: RGBA = (54, 38, 32, 255)
    duster_hi: RGBA = (82, 58, 46, 255)
    brass: RGBA = (212, 166, 82, 255)
    silver: RGBA = (210, 218, 226, 255)
    gun_metal: RGBA = (92, 96, 106, 255)
    gun_grip: RGBA = (132, 78, 42, 255)
    boot: RGBA = (42, 28, 22, 255)

    # Per-state motion offsets
    bob_y = 0.0
    lean_x = 0.0
    coat_sway = 0.0
    left_leg_x = -12.0
    right_leg_x = 12.0
    left_foot_y = 92.0
    right_foot_y = 92.0

    if anim == "idle":
        bob_y = math.sin(frame * math.pi * 0.5) * 2.5
        coat_sway = math.sin(frame * math.pi * 0.5) * 3.0
    elif anim == "walk":
        phase = frame * math.pi * 0.5
        bob_y = -abs(math.sin(phase)) * 6.0
        lean_x = 4.0
        coat_sway = -6.0 + math.sin(phase) * 5.0
        left_leg_x = -14.0 + math.sin(phase) * 18.0
        right_leg_x = 12.0 - math.sin(phase) * 18.0
        left_foot_y = 92.0 - max(0.0, math.cos(phase)) * 9.0
        right_foot_y = 92.0 - max(0.0, -math.cos(phase)) * 9.0
    elif anim == "shoot":
        recoil = [0.0, -5.0, -8.0, -2.0][frame]
        lean_x = 6.0 + recoil
        bob_y = [0.0, -2.0, 1.0, 0.0][frame]
        coat_sway = -8.0 + recoil
    elif anim == "reload":
        bob_y = [0.0, 3.0, 4.0, 1.0][frame]
        lean_x = 2.0
        coat_sway = 2.0

    tx = cx + lean_x
    ty = cy + bob_y

    # Legs & boots
    canvas.line(tx - 8, ty + 34, tx + left_leg_x, oy + 128 + left_foot_y - 6, 9, bone_shade)
    canvas.line(tx + 8, ty + 34, tx + right_leg_x, oy + 128 + right_foot_y - 6, 9, bone)
    canvas.ellipse(tx + left_leg_x + 4, oy + 128 + left_foot_y, 13, 7, boot)
    canvas.ellipse(tx + right_leg_x + 5, oy + 128 + right_foot_y, 13, 7, boot)

    # Long duster coat torso + swaying tails
    canvas.rect(tx - 24, ty - 24, 48, 66, duster)
    canvas.rect(tx - 24, ty - 24, 20, 64, duster_hi)
    # Coat tails
    canvas.line(tx - 18, ty + 36, tx - 26 + coat_sway, ty + 74, 16, duster)
    canvas.line(tx + 14, ty + 36, tx + 18 + coat_sway * 0.5, ty + 72, 14, duster)
    # Brass filigree trim & belt
    canvas.rect(tx - 24, ty + 24, 48, 7, (38, 24, 18, 255))
    canvas.rect(tx - 4, ty + 23, 12, 9, brass)
    # Sheriff star on chest
    canvas.circle(tx + 9, ty - 6, 6.5, silver)
    canvas.circle(tx + 9, ty - 6, 2.5, brass)

    # Skull head & jaw
    head_x = tx + 2
    head_y = ty - 48
    canvas.ellipse(head_x, head_y, 18, 20, bone)
    canvas.rect(head_x - 10, head_y + 10, 20, 10, bone_shade)
    # Eye sockets & nose
    canvas.circle(head_x + 6, head_y - 2, 4.2, socket)
    canvas.circle(head_x - 5, head_y - 2, 3.8, socket)
    canvas.circle(head_x + 1, head_y + 5, 2.2, socket)

    # Wide-brim cavalry hat
    hat_y = head_y - 16
    canvas.ellipse(head_x, hat_y, 38, 8, hat_dark)
    canvas.rect(head_x - 18, hat_y - 22, 36, 22, hat_dark)
    canvas.rect(head_x - 18, hat_y - 5, 36, 5, hat_band)

    # Arms + six-shooter revolver per animation
    shoulder_x = tx + 14
    shoulder_y = ty - 14
    if anim == "shoot":
        recoil_angle = [0.0, -0.08, -0.28, -0.05][frame]
        hand_x = shoulder_x + 36 * math.cos(recoil_angle)
        hand_y = shoulder_y + 36 * math.sin(recoil_angle)
        canvas.line(shoulder_x, shoulder_y, hand_x, hand_y, 8, duster_hi)
        # Revolver barrel + cylinder
        barrel_x = hand_x + 26 * math.cos(recoil_angle)
        barrel_y = hand_y + 26 * math.sin(recoil_angle)
        canvas.line(hand_x, hand_y, barrel_x, barrel_y, 6, gun_metal)
        canvas.circle(hand_x + 6, hand_y + 2, 5.5, brass)
        canvas.line(hand_x, hand_y, hand_x - 5, hand_y + 10, 5, gun_grip)
        # Muzzle flash on frames 1 & 2, smoke on frame 3
        if frame == 1:
            canvas.circle(barrel_x + 12, barrel_y, 18, (255, 192, 64, 210))
            canvas.circle(barrel_x + 8, barrel_y, 10, (255, 248, 200, 255))
        elif frame == 2:
            canvas.circle(barrel_x + 16, barrel_y - 2, 13, (255, 148, 48, 175))
            canvas.circle(barrel_x + 10, barrel_y, 6, (255, 232, 160, 220))
        elif frame == 3:
            canvas.circle(barrel_x + 12, barrel_y - 8, 9, (210, 205, 198, 110))
            canvas.circle(barrel_x + 20, barrel_y - 16, 7, (200, 196, 190, 75))
    elif anim == "reload":
        # Revolver tilted up near chest, cylinder swung out, left hand loading shells
        gun_x = tx + 22
        gun_y = ty - 2
        canvas.line(shoulder_x, shoulder_y, gun_x, gun_y, 8, duster_hi)
        canvas.line(gun_x, gun_y, gun_x + 12, gun_y - 18, 6, gun_metal)
        canvas.line(gun_x, gun_y, gun_x - 6, gun_y + 9, 5, gun_grip)
        # Swung-out brass cylinder
        cyl_offset = [6.0, 11.0, 10.0, 3.0][frame]
        canvas.circle(gun_x + cyl_offset, gun_y - 7, 6.0, brass)
        # Left hand bringing rounds up
        lh_x = tx - 14 + [12.0, 28.0, 32.0, 22.0][frame]
        lh_y = ty + [12.0, -4.0, -8.0, 2.0][frame]
        canvas.line(tx - 16, ty - 12, lh_x, lh_y, 7, duster)
        canvas.circle(lh_x, lh_y, 4.5, bone)
        if frame in (1, 2):
            # Gleaming brass cartridges
            canvas.rect(lh_x + 2, lh_y - 7, 4, 8, (255, 218, 92, 255))
            canvas.rect(lh_x + 7, lh_y - 6, 4, 8, (255, 218, 92, 255))
        elif frame == 3:
            # Snap-shut sparkle
            canvas.circle(gun_x + 6, gun_y - 8, 9, (255, 240, 170, 170))
    else:
        # Idle or walk arm holding revolver ready at hip
        swing = math.sin(frame * math.pi * 0.5) * (10.0 if anim == "walk" else 2.0)
        hand_x = shoulder_x + 14 + swing * 0.5
        hand_y = shoulder_y + 28
        canvas.line(shoulder_x, shoulder_y, hand_x, hand_y, 8, duster_hi)
        canvas.line(hand_x, hand_y, hand_x + 20, hand_y + 4, 5, gun_metal)
        canvas.circle(hand_x + 5, hand_y + 2, 4.5, brass)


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


def generate_skully_sheet(output_path: Path) -> Path:
    canvas = _Canvas(SHEET_W, SHEET_H)
    anims = ("idle", "walk", "shoot", "reload")
    for row, anim in enumerate(anims):
        for col in range(COLS):
            _draw_skully_frame(canvas, col * FRAME_SIZE, row * FRAME_SIZE, anim, col)
    _write_png(output_path, canvas)
    return output_path


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    out = generate_skully_sheet(root / "assets" / "sprites" / "characters" / "skully_gulch_sheet.png")
    print(f"generate_skully_sheet: wrote {out.relative_to(root)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
