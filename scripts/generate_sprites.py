#!/usr/bin/env python3
"""Generate the Skully Gulch sprite PNGs with the Python standard library.

The image-provider credits needed for painted reference art are unavailable, so
this module renders deterministic, layered, alpha-matted concept sprites at the
sizes declared in assets/sprites/manifest.json. It is intentionally dependency
free: CI can regenerate every required asset with `make sprites`.

The output is not a replacement for a painted final pass; it is a readable,
reproducible stand-in with the correct silhouettes, palette, lighting direction,
dimensions, and alpha channel so import, asset validation, and animation slicing
can proceed.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import struct
import sys
import zlib
from pathlib import Path
from typing import Callable, Iterable

PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
SIZE = 1024
Color = tuple[int, int, int]
RGBA = tuple[int, int, int, int]
Shade = Callable[[float, float], float]

# Shared palette: bone, ochre, rust, charcoal, Gothic silver and brass.
BONE = (222, 205, 170)
BONE_DARK = (150, 132, 103)
OCHRE = (186, 143, 86)
SAND = (214, 180, 122)
RUST = (139, 72, 45)
CHARCOAL = (39, 36, 38)
IRON = (74, 72, 75)
SILVER = (178, 184, 190)
BRASS = (190, 151, 74)
GREEN = (78, 116, 72)
GREEN_DARK = (43, 70, 46)
AMBER = (176, 111, 54)
VOID = (18, 16, 19)


def clamp(value: float, low: int = 0, high: int = 255) -> int:
    return max(low, min(high, int(value)))


def light_shade(nx: float, ny: float) -> float:
    """Key light from the upper left, matching the art brief."""
    return 1.18 - 0.34 * nx - 0.26 * ny


def bright_shade(nx: float, ny: float) -> float:
    return 1.28 - 0.26 * nx - 0.18 * ny


def dark_shade(nx: float, ny: float) -> float:
    return 0.92 - 0.22 * nx - 0.14 * ny


def noise2(x: int, y: int, seed: int) -> float:
    value = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    value = ((value ^ (value >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((value ^ (value >> 16)) & 0xFF) / 255.0


def seeded_points(seed: int, count: int, x0: int, x1: int, y0: int, y1: int) -> Iterable[tuple[int, int]]:
    for i in range(count):
        yield (
            x0 + int(noise2(i, 0, seed) * (x1 - x0)),
            y0 + int(noise2(i, 1, seed) * (y1 - y0)),
        )


class Canvas:
    """Tiny RGBA software canvas with painterly primitives."""

    def __init__(self, size: int = SIZE) -> None:
        self.size = size
        self.pixels = bytearray(size * size * 4)

    def _blend(self, x: int, y: int, color: Color | RGBA, alpha: int = 255, multiplier: float = 1.0) -> None:
        if x < 0 or y < 0 or x >= self.size or y >= self.size or alpha <= 0:
            return
        idx = (y * self.size + x) * 4
        r = clamp(color[0] * multiplier)
        g = clamp(color[1] * multiplier)
        b = clamp(color[2] * multiplier)
        if alpha >= 255:
            self.pixels[idx : idx + 4] = bytes((r, g, b, 255))
            return
        old_a = self.pixels[idx + 3]
        if old_a == 0:
            self.pixels[idx : idx + 4] = bytes((r, g, b, alpha))
            return
        out_a = alpha + old_a * (255 - alpha) // 255
        factor_a = alpha * 255
        factor_b = old_a * (255 - alpha)
        total = factor_a + factor_b
        self.pixels[idx] = clamp((r * factor_a + self.pixels[idx] * factor_b) // total) if total else r
        self.pixels[idx + 1] = clamp((g * factor_a + self.pixels[idx + 1] * factor_b) // total) if total else g
        self.pixels[idx + 2] = clamp((b * factor_a + self.pixels[idx + 2] * factor_b) // total) if total else b
        self.pixels[idx + 3] = out_a

    def set_pixel(self, x: int, y: int, color: Color | RGBA, alpha: int = 255) -> None:
        self._blend(x, y, color, alpha)

    def fill_polygon(
        self,
        points: Iterable[tuple[float, float]],
        color: Color,
        alpha: int = 255,
        shade: Shade | None = light_shade,
    ) -> None:
        pts = [(float(x), float(y)) for x, y in points]
        if len(pts) < 3:
            return
        min_x = max(0, int(math.floor(min(p[0] for p in pts))))
        max_x = min(self.size - 1, int(math.ceil(max(p[0] for p in pts))))
        min_y = max(0, int(math.floor(min(p[1] for p in pts))))
        max_y = min(self.size - 1, int(math.ceil(max(p[1] for p in pts))))
        width = max(1.0, max(p[0] for p in pts) - min(p[0] for p in pts))
        height = max(1.0, max(p[1] for p in pts) - min(p[1] for p in pts))
        for py in range(min_y, max_y + 1):
            scan_y = py + 0.5
            crossings: list[float] = []
            for i, (x1, y1) in enumerate(pts):
                x2, y2 = pts[(i + 1) % len(pts)]
                if (y1 <= scan_y < y2) or (y2 <= scan_y < y1):
                    crossings.append(x1 + (scan_y - y1) * (x2 - x1) / (y2 - y1))
            crossings.sort()
            for pair in range(0, len(crossings) - 1, 2):
                xa = max(min_x, int(math.ceil(crossings[pair])))
                xb = min(max_x, int(math.floor(crossings[pair + 1])))
                for px in range(xa, xb + 1):
                    nx = (px - min_x) / width
                    ny = (py - min_y) / height
                    multiplier = shade(nx, ny) if shade else 1.0
                    self._blend(px, py, color, alpha, multiplier)

    def ellipse(
        self,
        cx: float,
        cy: float,
        rx: float,
        ry: float,
        color: Color,
        alpha: int = 255,
        shade: Shade | None = light_shade,
        rotation: float = 0.0,
        steps: int = 40,
    ) -> None:
        cos_r, sin_r = math.cos(rotation), math.sin(rotation)
        points: list[tuple[float, float]] = []
        for i in range(steps):
            angle = 2 * math.pi * i / steps
            ox, oy = rx * math.cos(angle), ry * math.sin(angle)
            points.append((cx + ox * cos_r - oy * sin_r, cy + ox * sin_r + oy * cos_r))
        self.fill_polygon(points, color, alpha, shade)

    def rect(
        self,
        x: float,
        y: float,
        width: float,
        height: float,
        color: Color,
        alpha: int = 255,
        shade: Shade | None = light_shade,
    ) -> None:
        self.fill_polygon(
            [(x, y), (x + width, y), (x + width, y + height), (x, y + height)],
            color,
            alpha,
            shade,
        )

    def line(
        self,
        x1: float,
        y1: float,
        x2: float,
        y2: float,
        width: float,
        color: Color,
        alpha: int = 255,
        shade: Shade | None = light_shade,
    ) -> None:
        dx, dy = x2 - x1, y2 - y1
        length = math.hypot(dx, dy)
        if length < 0.001:
            self.ellipse(x1, y1, width / 2, width / 2, color, alpha, shade, steps=12)
            return
        nx, ny = -dy / length * width / 2, dx / length * width / 2
        self.fill_polygon(
            [(x1 + nx, y1 + ny), (x2 + nx, y2 + ny), (x2 - nx, y2 - ny), (x1 - nx, y1 - ny)],
            color,
            alpha,
            shade,
        )

    def star(
        self,
        cx: float,
        cy: float,
        outer: float,
        inner: float,
        points: int,
        color: Color,
        alpha: int = 255,
        shade: Shade | None = bright_shade,
    ) -> None:
        vertices: list[tuple[float, float]] = []
        for i in range(points * 2):
            radius = outer if i % 2 == 0 else inner
            angle = -math.pi / 2 + math.pi * i / points
            vertices.append((cx + math.cos(angle) * radius, cy + math.sin(angle) * radius))
        self.fill_polygon(vertices, color, alpha, shade)

    def apply_painterly_texture(self, seed: int) -> None:
        for index in range(0, len(self.pixels), 4):
            alpha = self.pixels[index + 3]
            if alpha == 0:
                continue
            pixel = index // 4
            x, y = pixel % self.size, pixel // self.size
            light = 1.10 - 0.28 * (x / self.size) - 0.20 * (y / self.size)
            grain = noise2(x // 3, y // 3, seed) * 0.16 - 0.08
            multiplier = clamp(int((light + grain) * 100), 55, 135) / 100
            self.pixels[index] = clamp(self.pixels[index] * multiplier)
            self.pixels[index + 1] = clamp(self.pixels[index + 1] * multiplier)
            self.pixels[index + 2] = clamp(self.pixels[index + 2] * multiplier)

    def to_png_bytes(self) -> bytes:
        stride = self.size * 4
        raw = bytearray()
        for row in range(self.size):
            start = row * stride
            raw.append(0)
            raw.extend(self.pixels[start : start + stride])
        return (
            PNG_SIGNATURE
            + png_chunk(b"IHDR", struct.pack(">IIBBBBB", self.size, self.size, 8, 6, 0, 0, 0))
            + png_chunk(b"IDAT", zlib.compress(bytes(raw), 9))
            + png_chunk(b"IEND", b"")
        )


def png_chunk(kind: bytes, data: bytes) -> bytes:
    return (
        struct.pack(">I", len(data))
        + kind
        + data
        + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
    )


def seed_for(asset_id: str) -> int:
    return int.from_bytes(hashlib.sha256(asset_id.encode("utf-8")).digest()[:4], "big")


def draw_skully(c: Canvas, seed: int) -> None:
    # Coat and tails.
    c.fill_polygon(
        [(365, 430), (455, 385), (585, 385), (675, 430), (700, 760),
         (625, 735), (600, 900), (520, 865), (440, 900), (415, 735), (340, 760)],
        CHARCOAL,
        shade=dark_shade,
    )
    c.fill_polygon([(430, 420), (510, 470), (470, 820), (405, 760)], (62, 55, 55), shade=dark_shade)
    c.fill_polygon([(590, 420), (525, 470), (565, 820), (635, 760)], (52, 48, 51), shade=dark_shade)
    # Brass filigree on the duster.
    for y in range(500, 780, 58):
        c.line(438, y, 470, y + 18, 5, BRASS, alpha=190)
        c.line(590, y, 560, y + 18, 5, BRASS, alpha=190)
    # Arms and bone hands.
    c.line(405, 470, 360, 650, 62, (54, 49, 51), shade=dark_shade)
    c.line(635, 470, 690, 640, 62, (48, 44, 47), shade=dark_shade)
    c.ellipse(356, 670, 34, 26, BONE, shade=bright_shade)
    c.ellipse(694, 654, 34, 26, BONE, shade=bright_shade)
    # Revolver.
    c.rect(682, 610, 105, 26, IRON, shade=dark_shade)
    c.rect(742, 594, 62, 16, SILVER, shade=bright_shade)
    c.ellipse(703, 624, 25, 27, (58, 56, 60), shade=dark_shade)
    c.line(792, 592, 844, 578, 10, BRASS, alpha=220)
    # Sheriff star over the ribs.
    c.star(514, 520, 46, 20, 5, SILVER)
    c.star(514, 520, 22, 10, 5, CHARCOAL, shade=dark_shade)
    # Ribs and spine visible in the open coat.
    for i in range(5):
        y = 470 + i * 34
        c.line(470, y, 560, y + 10, 9, BONE_DARK, shade=bright_shade)
    c.line(515, 445, 515, 640, 12, BONE, shade=bright_shade)
    # Skull and jaw.
    c.ellipse(512, 285, 102, 108, BONE, shade=bright_shade)
    c.fill_polygon(
        [(458, 340), (566, 340), (552, 400), (522, 418), (490, 418), (470, 400)],
        BONE,
        shade=bright_shade,
    )
    c.ellipse(478, 282, 29, 25, VOID, shade=None)
    c.ellipse(548, 282, 29, 25, VOID, shade=None)
    c.fill_polygon([(512, 315), (494, 352), (530, 352)], (96, 82, 66), shade=dark_shade)
    for x in range(486, 542, 12):
        c.line(x, 382, x, 408, 3, BONE_DARK, shade=None)
    # Cracks for age.
    c.line(545, 220, 565, 248, 4, BONE_DARK, alpha=180, shade=None)
    c.line(565, 248, 552, 272, 3, BONE_DARK, alpha=160, shade=None)
    # cavalry hat.
    c.ellipse(512, 198, 178, 40, (31, 29, 32), shade=dark_shade)
    c.fill_polygon(
        [(420, 198), (438, 92), (584, 92), (608, 198)],
        (34, 31, 34),
        shade=dark_shade,
    )
    c.rect(430, 170, 164, 20, RUST, alpha=220, shade=dark_shade)
    c.line(430, 178, 594, 178, 4, BRASS, alpha=200, shade=None)
    c.ellipse(512, 104, 72, 16, (58, 52, 52), alpha=160, shade=dark_shade)
    # Boots.
    c.fill_polygon([(430, 820), (505, 820), (500, 918), (404, 918)], (34, 31, 33), shade=dark_shade)
    c.fill_polygon([(525, 820), (600, 820), (626, 918), (530, 918)], (30, 28, 31), shade=dark_shade)


def draw_dust_devil(c: Canvas, seed: int) -> None:
    for i in range(17):
        t = i / 16
        y = 180 + t * 690
        cx = 512 + math.sin(i * 0.72 + 0.4) * 76
        rx = 210 - t * 120 + noise2(i, 3, seed) * 34
        ry = 48 + noise2(i, 5, seed) * 18
        color = SAND if i % 3 else OCHRE
        c.ellipse(cx, y, rx, ry, color, alpha=196, shade=light_shade, rotation=math.sin(i) * 0.12)
        c.ellipse(cx + 18, y - 12, rx * 0.62, ry * 0.48, (232, 205, 154), alpha=110, shade=bright_shade)
    # Inner dark vortex.
    for i in range(13):
        y = 220 + i * 52
        c.ellipse(512 + math.sin(i * 0.9) * 28, y, 68 - i * 2, 24, (112, 82, 58), alpha=120, shade=dark_shade)
    # Airborne sand and debris.
    for x, y in seeded_points(seed, 220, 190, 840, 120, 920):
        size = 2 + int(noise2(x, y, seed) * 7)
        c.ellipse(x, y, size, size, SAND, alpha=150, shade=None)
    for i in range(26):
        x, y = next(seeded_points(seed + i, 1, 300, 730, 200, 880))
        c.fill_polygon(
            [(x, y), (x + 16, y + 5), (x + 4, y + 26)],
            BONE if i % 2 else RUST,
            alpha=210,
            shade=bright_shade,
        )


def draw_grave_hound(c: Canvas, seed: int) -> None:
    # Tail first so the body overlaps it.
    c.line(730, 470, 820, 405, 18, BONE_DARK, shade=bright_shade)
    c.line(820, 405, 858, 440, 14, BONE, shade=bright_shade)
    c.line(858, 440, 880, 410, 8, BONE_DARK, shade=None)
    # Ribcage.
    c.ellipse(520, 520, 262, 116, BONE_DARK, shade=bright_shade)
    c.ellipse(505, 500, 220, 82, (196, 178, 143), shade=bright_shade)
    for i in range(7):
        x = 360 + i * 50
        c.line(x, 466, x + 8, 572, 11, BONE, shade=bright_shade)
    for i in range(8):
        x = 334 + i * 48
        c.ellipse(x, 432 + math.sin(i) * 8, 16, 12, BONE, shade=bright_shade)
    # Legs with visible joints.
    for x, bend in ((390, 700), (455, 720), (600, 716), (665, 694)):
        c.line(x, 585, x + 12, bend, 20, BONE_DARK, shade=bright_shade)
        c.ellipse(x + 12, bend, 20, 16, BONE, shade=bright_shade)
        c.line(x + 12, bend, x + 34, 828, 15, BONE, shade=bright_shade)
        c.ellipse(x + 42, 836, 30, 12, (122, 104, 80), shade=dark_shade)
    # Skull and snout.
    c.ellipse(270, 442, 96, 72, BONE, shade=bright_shade)
    c.fill_polygon([(190, 440), (268, 414), (268, 482)], BONE, shade=bright_shade)
    c.ellipse(238, 430, 23, 20, VOID, shade=None)
    c.fill_polygon([(176, 438), (206, 452), (176, 466)], (74, 58, 48), shade=dark_shade)
    c.line(206, 486, 300, 496, 8, BONE_DARK, shade=None)
    # Rust collar and torn harness.
    c.line(324, 452, 352, 570, 28, RUST, shade=dark_shade)
    c.ellipse(340, 516, 13, 13, BRASS, shade=bright_shade)
    c.fill_polygon([(430, 456), (540, 448), (560, 500), (420, 506)], (64, 50, 42), alpha=220, shade=dark_shade)


def draw_cactus_goolem(c: Canvas, seed: int) -> None:
    # Rooted feet.
    c.fill_polygon([(430, 790), (520, 760), (610, 790), (660, 900), (520, 870), (380, 900)], GREEN_DARK, shade=dark_shade)
    # Arms behind the torso.
    c.line(400, 520, 300, 520, 74, GREEN, shade=light_shade)
    c.line(300, 520, 286, 390, 68, GREEN, shade=light_shade)
    c.line(640, 540, 750, 540, 72, GREEN, shade=light_shade)
    c.line(750, 540, 770, 430, 64, GREEN, shade=light_shade)
    # Torso.
    c.ellipse(520, 520, 158, 330, GREEN, shade=light_shade)
    c.ellipse(500, 500, 118, 292, (92, 134, 82), alpha=200, shade=bright_shade)
    for offset in (-92, -46, 0, 46, 92):
        c.line(520 + offset, 260, 520 + offset, 790, 6, GREEN_DARK, alpha=170, shade=None)
    # Coffin plate fused to the chest.
    c.fill_polygon(
        [(520, 388), (598, 430), (586, 626), (520, 676), (454, 626), (442, 430)],
        IRON,
        shade=dark_shade,
    )
    c.fill_polygon(
        [(520, 412), (576, 446), (566, 610), (520, 648), (474, 610), (464, 446)],
        (96, 88, 80),
        shade=light_shade,
    )
    for x, y in ((470, 452), (570, 452), (478, 618), (562, 618)):
        c.ellipse(x, y, 10, 10, RUST, shade=bright_shade)
    c.line(520, 462, 520, 604, 8, RUST, alpha=210, shade=None)
    c.line(486, 500, 554, 500, 8, RUST, alpha=210, shade=None)
    # Eyes.
    c.ellipse(482, 330, 20, 12, (240, 196, 90), shade=bright_shade)
    c.ellipse(558, 330, 20, 12, (240, 196, 90), shade=bright_shade)
    # Thorns along the silhouette.
    for i in range(54):
        angle = 2 * math.pi * i / 54
        x = 520 + math.cos(angle) * 158
        y = 520 + math.sin(angle) * 330
        dx, dy = math.cos(angle) * 22, math.sin(angle) * 28
        c.fill_polygon([(x, y), (x + dx, y + dy), (x - dy * 0.3, y + dx * 0.3)], BONE_DARK, alpha=220, shade=bright_shade)


def draw_gilded_vulture(c: Canvas, seed: int) -> None:
    # Wing fans.
    for side in (-1, 1):
        for i in range(7):
            span = 300 + i * 34
            tip_y = 250 + i * 58
            c.fill_polygon(
                [(512, 440), (512 + side * 130, 360),
                 (512 + side * span, tip_y), (512 + side * (span - 40), tip_y + 90)],
                (54 + i * 5, 48 + i * 4, 46 + i * 3),
                alpha=235,
                shade=dark_shade,
            )
            c.line(512 + side * 140, 372, 512 + side * span, tip_y, 7, BONE_DARK, alpha=160, shade=None)
    # Body and ragged feathers.
    c.ellipse(512, 520, 112, 186, (45, 41, 43), shade=dark_shade)
    for i in range(9):
        x = 440 + (i % 3) * 70 + noise2(i, 8, seed) * 14
        y = 590 + (i // 3) * 58
        c.fill_polygon([(x - 34, y), (x + 34, y), (x + 10, y + 74), (x - 12, y + 62)], (63, 56, 52), shade=dark_shade)
    # Gilded Victorian mask.
    c.fill_polygon(
        [(512, 270), (596, 306), (580, 392), (512, 430), (444, 392), (428, 306)],
        BRASS,
        shade=bright_shade,
    )
    c.fill_polygon([(512, 300), (562, 322), (550, 382), (512, 404), (474, 382), (462, 322)], (222, 190, 108), shade=bright_shade)
    c.ellipse(478, 344, 18, 18, VOID, shade=None)
    c.ellipse(546, 344, 18, 18, VOID, shade=None)
    c.ellipse(478, 344, 11, 11, (128, 196, 206), alpha=180, shade=bright_shade)
    c.ellipse(546, 344, 11, 11, (128, 196, 206), alpha=180, shade=bright_shade)
    c.fill_polygon([(500, 390), (524, 390), (512, 470)], (206, 160, 70), shade=bright_shade)
    # Talons.
    for x in (474, 550):
        c.line(x, 670, x - 12, 810, 16, BONE_DARK, shade=bright_shade)
        for claw in (-22, 0, 22):
            c.line(x - 12, 810, x - 12 + claw, 858, 8, BONE, shade=bright_shade)


def draw_snek(c: Canvas, seed: int) -> None:
    # Outer coil to inner coil; later strokes overlap earlier ones.
    segments = 150
    points: list[tuple[float, float]] = []
    for i in range(segments + 1):
        t = i / segments
        angle = -math.pi / 2 + t * math.pi * 4.4
        radius = 330 - t * 210
        points.append((512 + math.cos(angle) * radius, 610 + math.sin(angle) * radius * 0.72))
    for i in range(len(points) - 1):
        x1, y1 = points[i]
        x2, y2 = points[i + 1]
        thickness = 86 - i / len(points) * 26
        color = AMBER if i % 9 < 6 else (96, 72, 54)
        c.line(x1, y1, x2, y2, thickness, color, shade=light_shade)
        if i % 4 == 0:
            c.ellipse((x1 + x2) / 2, (y1 + y2) / 2, thickness * 0.28, thickness * 0.18, (214, 166, 96), alpha=150, shade=bright_shade)
    # Embedded broken badges and spurs.
    for i, t in enumerate((0.12, 0.34, 0.57, 0.78)):
        idx = int(t * (len(points) - 1))
        x, y = points[idx]
        c.star(x, y, 22, 10, 5, SILVER if i % 2 else BRASS, alpha=220)
    # Head rising from the inner coil.
    c.fill_polygon(
        [(452, 300), (520, 225), (604, 252), (640, 330), (592, 398), (486, 392)],
        (150, 96, 52),
        shade=bright_shade,
    )
    c.fill_polygon([(452, 330), (350, 356), (452, 392)], (176, 118, 64), shade=bright_shade)
    c.ellipse(556, 300, 20, 17, (238, 188, 78), shade=bright_shade)
    c.ellipse(560, 300, 7, 13, VOID, shade=None)
    c.line(410, 372, 300, 388, 7, VOID, shade=None)
    c.line(300, 388, 256, 364, 5, RUST, shade=None)
    c.line(300, 388, 252, 410, 5, RUST, shade=None)
    for i in range(7):
        x = 470 + i * 22
        c.ellipse(x, 376 + math.sin(i) * 6, 8, 10, BONE, shade=bright_shade)


RENDERERS: dict[str, Callable[[Canvas, int], None]] = {
    "player.skully": draw_skully,
    "enemy.dust_devil": draw_dust_devil,
    "enemy.grave_hound": draw_grave_hound,
    "enemy.cactus_goolem": draw_cactus_goolem,
    "enemy.gilded_vulture": draw_gilded_vulture,
    "boss.snek": draw_snek,
}


def render_sprite(asset_id: str, seed: int | None = None) -> bytes:
    """Render one sprite and return encoded PNG bytes."""
    renderer = RENDERERS.get(asset_id)
    if renderer is None:
        raise ValueError(f"no renderer registered for asset id {asset_id!r}")
    actual_seed = seed if seed is not None else seed_for(asset_id)
    canvas = Canvas(SIZE)
    renderer(canvas, actual_seed)
    canvas.apply_painterly_texture(actual_seed)
    return canvas.to_png_bytes()


def generate_from_manifest(
    root: Path,
    manifest: dict,
    only: Iterable[str] | None = None,
    force: bool = False,
) -> list[Path]:
    """Generate every manifest sprite that is missing (or force a rebuild)."""
    selected = set(only) if only else None
    written: list[Path] = []
    for entry in manifest.get("assets", []):
        asset_id = entry.get("id", "")
        if selected is not None and asset_id not in selected:
            continue
        relative = entry.get("path", "")
        if not relative:
            raise ValueError(f"asset {asset_id!r} has no path")
        destination = root / relative
        if destination.exists() and not force:
            continue
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(render_sprite(asset_id))
        written.append(destination)
    return written


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Generate Skully Gulch sprite PNGs from the manifest.")
    parser.add_argument("--root", default=None, help="project root (defaults to PROJECT_ROOT or cwd)")
    parser.add_argument("--manifest", default="assets/sprites/manifest.json")
    parser.add_argument("--only", action="append", help="generate only this asset id (repeatable)")
    parser.add_argument("--force", action="store_true", help="overwrite sprites that already exist")
    args = parser.parse_args(argv)

    root = Path(args.root or os.environ.get("PROJECT_ROOT", Path.cwd())).resolve()
    manifest_path = root / args.manifest
    if not manifest_path.is_file():
        print(f"generate_sprites: manifest not found: {manifest_path}", file=sys.stderr)
        return 1
    with manifest_path.open("r", encoding="utf-8") as handle:
        manifest = json.load(handle)
    try:
        written = generate_from_manifest(root, manifest, args.only, args.force)
    except ValueError as exc:
        print(f"generate_sprites: {exc}", file=sys.stderr)
        return 1
    if not written:
        print("generate_sprites: all requested sprites already exist (use --force to rebuild)")
        return 0
    for path in written:
        print(f"generate_sprites: wrote {path.relative_to(root)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
