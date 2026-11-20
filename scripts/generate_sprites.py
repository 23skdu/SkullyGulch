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
TABBY = (27, 28, 32)
TABBY_LIGHT = (58, 58, 63)
TABBY_STRIPE = (45, 45, 49)
TABBY_PINK = (126, 84, 84)
CAT_EYE = (188, 196, 92)
BANDANA_RED = (136, 48, 40)
RODENT_FUR = (150, 126, 92)
RODENT_LIGHT = (196, 172, 130)
RODENT_PINK = (178, 130, 118)
TWIG = (128, 96, 60)
TWIG_DARK = (92, 68, 44)
TWIG_LIGHT = (174, 142, 92)
SUNSET_HIGH = (68, 46, 82)
SUNSET_MID = (182, 84, 70)
SUNSET_LOW = (238, 148, 82)
SUN_GLOW = (246, 176, 96)
MESA_FAR = (122, 74, 68)
MESA_NEAR = (82, 54, 52)
DUNE_FAR = (204, 156, 100)
DUNE_NEAR = (172, 120, 72)
CACTUS_MAIN = (56, 94, 62)
CACTUS_LIGHT = (94, 134, 78)
SKULL_SHADOW = (92, 62, 48)
LEATHER = (128, 72, 48)
LEATHER_LIGHT = (176, 112, 68)
LEATHER_DARK = (78, 44, 36)
SOLE = (46, 38, 36)
STITCH = (214, 176, 118)


def mix_color(a: Color, b: Color, t: float) -> Color:
    """Linear blend used for the sunset sky gradient."""
    ratio = max(0.0, min(1.0, t))
    return tuple(int(a[i] + (b[i] - a[i]) * ratio) for i in range(3))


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
    # Single-action six-shooter: barrel, visible six-chamber cylinder, hammer,
    # trigger guard, and worn wooden grip.
    c.rect(690, 604, 120, 24, IRON, shade=dark_shade)
    c.rect(758, 590, 62, 14, SILVER, shade=bright_shade)
    c.ellipse(716, 616, 35, 31, (64, 62, 66), shade=light_shade)
    for i in range(6):
        angle = 2 * math.pi * i / 6
        c.ellipse(
            716 + math.cos(angle) * 21,
            616 + math.sin(angle) * 18,
            5,
            5,
            (24, 23, 26),
            shade=None,
        )
    c.ellipse(716, 616, 7, 7, BRASS, shade=bright_shade)
    c.line(700, 600, 688, 578, 8, SILVER, shade=bright_shade)
    c.line(692, 632, 670, 688, 12, (72, 52, 38), shade=dark_shade)
    c.line(670, 688, 704, 698, 10, (58, 42, 32), shade=dark_shade)
    c.line(800, 590, 852, 576, 9, BRASS, alpha=220)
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


def draw_hooch(c: Canvas, seed: int) -> None:
    """Hooch: the enormous ghost rat that haunts the end of Level 2."""
    spectral = (188, 210, 224)
    spectral_dark = (104, 126, 154)
    ghost_glow = (172, 244, 202)

    # Long naked tail curling out behind the hunched body.
    c.line(742, 660, 836, 612, 34, spectral_dark, alpha=170, shade=dark_shade)
    c.line(836, 612, 892, 690, 26, spectral_dark, alpha=150, shade=dark_shade)
    c.line(892, 690, 858, 772, 18, spectral, alpha=130, shade=dark_shade)

    # Oversized body and the ragged shroud hanging off it.
    c.ellipse(540, 590, 296, 218, spectral_dark, alpha=185, shade=dark_shade)
    c.ellipse(520, 560, 262, 186, spectral, alpha=170, shade=light_shade)
    for i in range(9):
        x = 300 + i * 58
        y = 690 + int(noise2(i, 3, seed) * 24)
        tail = 120 + int(noise2(i, 4, seed) * 70)
        c.fill_polygon(
            [(x, y), (x + 52, y), (x + 40, y + tail), (x + 12, y + tail - 24)],
            spectral,
            alpha=120,
            shade=dark_shade,
        )
    for x in (390, 470, 610, 690):
        c.line(x, 716, x + 8, 806, 22, spectral_dark, alpha=180, shade=bright_shade)
        c.ellipse(x + 12, 818, 26, 14, spectral, alpha=170, shade=bright_shade)

    # Head, muzzle, and two enormous ears.
    c.ellipse(300, 470, 132, 104, spectral, alpha=210, shade=bright_shade)
    c.fill_polygon([(196, 470), (300, 436), (300, 520)], spectral, alpha=210, shade=bright_shade)
    c.ellipse(300, 320, 86, 108, spectral_dark, alpha=190, shade=bright_shade)
    c.ellipse(300, 322, 62, 82, (150, 120, 138), alpha=150, shade=dark_shade)
    c.ellipse(404, 336, 74, 94, spectral_dark, alpha=180, shade=bright_shade)
    c.ellipse(404, 338, 52, 70, (150, 120, 138), alpha=140, shade=dark_shade)

    # Cold glowing eyes with slit pupils.
    c.ellipse(248, 448, 22, 18, ghost_glow, alpha=235, shade=bright_shade)
    c.ellipse(346, 448, 22, 18, ghost_glow, alpha=235, shade=bright_shade)
    c.ellipse(248, 448, 8, 14, VOID, shade=None)
    c.ellipse(346, 448, 8, 14, VOID, shade=None)

    # Twitching nose, whiskers, and yellowed teeth.
    c.ellipse(192, 492, 18, 13, (150, 96, 106), alpha=220, shade=bright_shade)
    for i in range(3):
        c.line(200, 500 + i * 12, 112, 476 + i * 22, 4, spectral, alpha=150, shade=None)
    for i in range(5):
        x = 214 + i * 20
        c.fill_polygon([(x, 516), (x + 14, 516), (x + 7, 542)], BONE, alpha=200, shade=bright_shade)

    # A faint spectral aura sells the "giant ghost" read at boss size.
    for i in range(16):
        angle = 2 * math.pi * i / 16
        px = 520 + math.cos(angle) * 330
        py = 560 + math.sin(angle) * 250
        c.ellipse(px, py, 10 + int(noise2(i, 7, seed) * 16), 8, ghost_glow, alpha=36, shade=None)


def draw_macaroni(c: Canvas, seed: int) -> None:
    """Macaroni: a black tabby with faint stripes and a dusty red bandana."""
    # Tail curls behind the sitting body.
    c.line(600, 690, 706, 660, 26, TABBY, shade=dark_shade)
    c.line(706, 660, 780, 580, 22, TABBY, shade=dark_shade)
    c.line(780, 580, 742, 498, 18, TABBY_LIGHT, shade=dark_shade)
    c.line(742, 498, 690, 506, 14, TABBY, shade=dark_shade)
    for i in range(9):
        t = i / 8
        x = 620 + t * 150
        y = 686 - t * 100 + math.sin(t * 4.0) * 30
        c.line(x - 6, y - 10, x + 6, y + 10, 4, TABBY_STRIPE, alpha=200, shade=None)
    # Haunches, torso, and flank stripes.
    c.ellipse(548, 676, 152, 122, TABBY, shade=dark_shade)
    c.ellipse(488, 538, 122, 178, TABBY, shade=dark_shade)
    c.ellipse(468, 556, 74, 142, TABBY_LIGHT, alpha=70, shade=bright_shade)
    for i in range(7):
        y = 450 + i * 42
        c.line(410, y, 520, y + 22, 9, TABBY_STRIPE, alpha=210, shade=None)
    # Front paws with toe lines.
    c.ellipse(432, 812, 42, 22, TABBY_LIGHT, shade=bright_shade)
    c.ellipse(536, 814, 42, 22, TABBY_LIGHT, shade=bright_shade)
    for x in (432, 536):
        c.line(x - 12, 816, x - 12, 826, 3, TABBY_STRIPE, shade=None)
        c.line(x, 816, x, 828, 3, TABBY_STRIPE, shade=None)
        c.line(x + 12, 816, x + 12, 826, 3, TABBY_STRIPE, shade=None)
    # Ears and head.
    c.fill_polygon([(372, 296), (396, 202), (448, 276)], TABBY, shade=dark_shade)
    c.fill_polygon([(520, 272), (574, 200), (586, 300)], TABBY, shade=dark_shade)
    c.fill_polygon([(390, 280), (404, 228), (436, 274)], TABBY_PINK, alpha=200, shade=dark_shade)
    c.fill_polygon([(532, 272), (562, 228), (570, 282)], TABBY_PINK, alpha=200, shade=dark_shade)
    c.ellipse(478, 330, 112, 96, TABBY, shade=dark_shade)
    c.ellipse(462, 352, 76, 58, TABBY_LIGHT, alpha=90, shade=bright_shade)
    # Forehead tabby M.
    c.line(430, 300, 452, 276, 7, TABBY_STRIPE, shade=None)
    c.line(452, 276, 478, 302, 7, TABBY_STRIPE, shade=None)
    c.line(478, 302, 506, 276, 7, TABBY_STRIPE, shade=None)
    c.line(506, 276, 528, 300, 7, TABBY_STRIPE, shade=None)
    # Amber eyes with slit pupils.
    for ex in (438, 520):
        c.ellipse(ex, 334, 25, 20, CAT_EYE, shade=bright_shade)
        c.ellipse(ex, 334, 6, 15, VOID, shade=None)
        c.ellipse(ex - 7, 326, 5, 4, (236, 236, 206), alpha=180, shade=None)
    # Muzzle, nose, and whiskers.
    c.ellipse(478, 378, 32, 22, TABBY_LIGHT, shade=bright_shade)
    c.fill_polygon([(468, 368), (488, 368), (478, 382)], TABBY_PINK, shade=None)
    for side in (-1, 1):
        for dy in (-10, 0, 10):
            c.line(478 + side * 26, 378 + dy, 478 + side * 116, 366 + dy * 2,
                   3, TABBY_LIGHT, alpha=190, shade=None)
    # Bandana and brass tag: the spaghetti-western sidekick tell.
    c.fill_polygon([(404, 442), (546, 442), (514, 508), (478, 482), (440, 508)],
                   BANDANA_RED, shade=dark_shade)
    c.line(412, 452, 538, 452, 5, (190, 96, 62), alpha=200, shade=None)
    c.ellipse(478, 498, 12, 14, BRASS, shade=bright_shade)


def draw_sand_rat(c: Canvas, seed: int) -> None:
    """A small dusty rodent: long tail, round ears, and buck teeth."""
    c.line(626, 628, 736, 700, 16, RODENT_PINK, shade=dark_shade)
    c.line(736, 700, 838, 646, 13, RODENT_PINK, shade=dark_shade)
    c.line(838, 646, 880, 690, 10, RODENT_FUR, shade=dark_shade)
    c.ellipse(520, 620, 224, 132, RODENT_FUR, shade=light_shade)
    c.ellipse(486, 650, 160, 92, RODENT_LIGHT, alpha=160, shade=bright_shade)
    c.ellipse(610, 738, 62, 20, RODENT_LIGHT, shade=bright_shade)
    c.ellipse(380, 736, 44, 18, RODENT_LIGHT, shade=bright_shade)
    c.ellipse(456, 736, 40, 18, RODENT_LIGHT, shade=bright_shade)
    c.ellipse(330, 540, 110, 90, RODENT_FUR, shade=bright_shade)
    c.ellipse(286, 456, 52, 54, RODENT_FUR, shade=bright_shade)
    c.ellipse(286, 456, 30, 32, RODENT_PINK, shade=dark_shade)
    c.ellipse(392, 462, 46, 48, RODENT_FUR, shade=bright_shade)
    c.ellipse(392, 462, 26, 28, RODENT_PINK, shade=dark_shade)
    c.ellipse(244, 566, 64, 40, RODENT_LIGHT, shade=bright_shade)
    c.ellipse(188, 558, 12, 10, RODENT_PINK, shade=None)
    c.ellipse(306, 520, 19, 19, VOID, shade=None)
    c.ellipse(300, 514, 6, 6, (238, 232, 206), alpha=200, shade=None)
    c.rect(198, 580, 22, 26, (232, 224, 196), shade=bright_shade)
    c.rect(224, 580, 22, 26, (232, 224, 196), shade=bright_shade)
    for dy in (-12, 0, 12):
        c.line(216, 578, 120, 560 + dy, 3, RODENT_LIGHT, alpha=190, shade=None)
    for x, y in seeded_points(seed, 40, 360, 700, 500, 720):
        c.line(x, y, x + 12, y - 10, 3, RODENT_LIGHT, alpha=130, shade=None)


def draw_sneklet(c: Canvas, seed: int) -> None:
    """A hatchling Snek: the boss silhouette shrunk to a wandering monster."""
    segments = 96
    points: list[tuple[float, float]] = []
    for i in range(segments + 1):
        t = i / segments
        angle = -math.pi / 2 + t * math.pi * 3.4
        radius = 236 - t * 150
        points.append((512 + math.cos(angle) * radius, 636 + math.sin(angle) * radius * 0.62))
    for i in range(len(points) - 1):
        x1, y1 = points[i]
        x2, y2 = points[i + 1]
        thickness = 58 - i / len(points) * 34
        color = AMBER if i % 7 < 5 else (104, 78, 54)
        c.line(x1, y1, x2, y2, thickness, color, shade=light_shade)
        if i % 5 == 0:
            c.ellipse(
                (x1 + x2) / 2,
                (y1 + y2) / 2,
                thickness * 0.26,
                thickness * 0.16,
                (214, 166, 96),
                alpha=130,
                shade=bright_shade,
            )
    c.fill_polygon(
        [(404, 366), (468, 300), (538, 322), (562, 386), (508, 438), (430, 428)],
        (158, 102, 56),
        shade=bright_shade,
    )
    c.ellipse(510, 352, 14, 12, (238, 188, 78), shade=bright_shade)
    c.ellipse(514, 352, 5, 9, VOID, shade=None)
    c.line(430, 404, 342, 418, 6, VOID, shade=None)
    c.line(342, 418, 306, 400, 4, RUST, shade=None)
    c.line(342, 418, 304, 438, 4, RUST, shade=None)
    for i in range(5):
        c.ellipse(442 + i * 20, 408 + math.sin(i) * 5, 6, 8, BONE, shade=bright_shade)


def draw_tumbleweed(c: Canvas, seed: int) -> None:
    """An open lattice of dry twigs; a rolling prop with no combat role."""
    cx = cy = 512
    for i in range(76):
        angle = 2 * math.pi * i / 76 + (noise2(i, 2, seed) - 0.5) * 0.22
        inner = 34 + noise2(i, 4, seed) * 88
        outer = 138 + noise2(i, 6, seed) * 120
        sweep = (noise2(i, 8, seed) - 0.5) * 0.85
        color = TWIG if i % 3 else TWIG_DARK
        c.line(
            cx + math.cos(angle) * inner,
            cy + math.sin(angle) * inner,
            cx + math.cos(angle + sweep) * outer,
            cy + math.sin(angle + sweep) * outer,
            4 + int(noise2(i, 9, seed) * 4),
            color,
            alpha=225,
            shade=dark_shade,
        )
    for ring in (96, 150, 206):
        for i in range(30):
            a1 = 2 * math.pi * i / 30 + ring * 0.01
            a2 = 2 * math.pi * (i + 1) / 30 + ring * 0.01
            if noise2(i, ring, seed) < 0.28:
                continue
            c.line(
                cx + math.cos(a1) * ring,
                cy + math.sin(a1) * ring,
                cx + math.cos(a2) * (ring + 16),
                cy + math.sin(a2) * (ring + 16),
                5,
                TWIG_LIGHT,
                alpha=170,
                shade=dark_shade,
            )
    for x, y in seeded_points(seed, 90, 300, 724, 300, 724):
        radius_sq = (x - cx) ** 2 + (y - cy) ** 2
        if 70 < radius_sq < 250 ** 2:
            color = TWIG_LIGHT if noise2(x, y, seed) > 0.5 else TWIG
            c.ellipse(x, y, 5, 3, color, alpha=200, shade=None)


def draw_main_menu_background(c: Canvas, seed: int) -> None:
    """Sunset desert plate: mesas, saguaros, tumbleweeds, and a cow skull."""
    # Sunset sky, brightest at the horizon.
    for y in range(0, 640, 2):
        t = y / 640
        color = (
            mix_color(SUNSET_HIGH, SUNSET_MID, t / 0.62)
            if t < 0.62
            else mix_color(SUNSET_MID, SUNSET_LOW, (t - 0.62) / 0.38)
        )
        c.rect(0, y, 1024, 2, color, shade=None)
    for radius, alpha in ((246, 26), (184, 38), (126, 56)):
        c.ellipse(690, 506, radius, radius * 0.78, SUN_GLOW, alpha=alpha, shade=None)
    c.ellipse(690, 506, 66, 66, (255, 222, 158), shade=bright_shade)
    for i in range(10):
        x = int(noise2(i, 11, seed) * 980) - 60
        y = 130 + i * 34 + int(noise2(i, 12, seed) * 26)
        c.ellipse(x, y, 200 + noise2(i, 13, seed) * 120, 14 + noise2(i, 14, seed) * 12,
                  (76, 50, 70), alpha=62, shade=None)

    # Layered mesas and dunes.
    c.fill_polygon(
        [(0, 566), (110, 474), (268, 474), (336, 540), (492, 540),
         (566, 452), (762, 452), (838, 548), (1024, 516), (1024, 660), (0, 660)],
        MESA_FAR, alpha=228, shade=dark_shade,
    )
    c.fill_polygon(
        [(0, 608), (164, 526), (318, 548), (420, 596), (612, 570),
         (720, 508), (892, 540), (1024, 586), (1024, 700), (0, 700)],
        MESA_NEAR, alpha=238, shade=dark_shade,
    )

    def dune_band(base_y: int, amplitude: float, color: Color, phase: float) -> None:
        points = [(0, base_y + math.sin(phase) * amplitude)]
        for x in range(64, 1025, 64):
            y = base_y + math.sin(x / 210 + phase) * amplitude + noise2(x, 15, seed) * 12
            points.append((x, y))
        points.extend([(1024, 1024), (0, 1024)])
        c.fill_polygon(points, color, shade=dark_shade)

    dune_band(636, 26, DUNE_FAR, 0.4)
    dune_band(714, 34, DUNE_NEAR, 1.8)

    def saguaro(x: int, base_y: int, height: int, width: int, arms: bool) -> None:
        top = base_y - height
        c.line(x, base_y, x, top, width, CACTUS_MAIN, shade=dark_shade)
        c.ellipse(x, top, width * 0.5, width * 0.5, CACTUS_MAIN, shade=dark_shade)
        if arms:
            elbow_y = top + height * 0.48
            c.line(x, elbow_y, x - 56, elbow_y - 26, width * 0.72, CACTUS_MAIN, shade=dark_shade)
            c.line(x - 56, elbow_y - 26, x - 56, top + height * 0.18,
                   width * 0.72, CACTUS_MAIN, shade=dark_shade)
            c.ellipse(x - 56, top + height * 0.18, width * 0.36, width * 0.36,
                      CACTUS_MAIN, shade=dark_shade)
            right_y = top + height * 0.62
            c.line(x, right_y, x + 62, right_y - 18, width * 0.64, CACTUS_MAIN, shade=dark_shade)
            c.line(x + 62, right_y - 18, x + 62, top + height * 0.34,
                   width * 0.64, CACTUS_MAIN, shade=dark_shade)
            c.ellipse(x + 62, top + height * 0.34, width * 0.32, width * 0.32,
                      CACTUS_MAIN, shade=dark_shade)
        for rib in range(3):
            offset = (rib - 1) * width * 0.24
            c.line(x + offset, base_y - 8, x + offset, top + 16, 2,
                   CACTUS_LIGHT, alpha=160, shade=None)
        for i in range(24):
            px = x + int((noise2(i, 21, seed) - 0.5) * width * 1.6)
            py = top + int(noise2(i, 22, seed) * height)
            c.line(px, py, px + (4 if i % 2 else -4), py - 3, 2,
                   CACTUS_LIGHT, alpha=150, shade=None)

    saguaro(158, 806, 306, 30, True)
    saguaro(884, 790, 248, 25, True)
    saguaro(344, 742, 132, 17, False)

    def small_tumbleweed(cx: int, cy: int, radius: int, plant_seed: int) -> None:
        for i in range(36):
            angle = 2 * math.pi * i / 36 + (noise2(i, 31, plant_seed) - 0.5) * 0.24
            inner = radius * (0.12 + noise2(i, 32, plant_seed) * 0.34)
            outer = radius * (0.82 + noise2(i, 33, plant_seed) * 0.28)
            sweep = (noise2(i, 34, plant_seed) - 0.5) * 0.9
            c.line(
                cx + math.cos(angle) * inner,
                cy + math.sin(angle) * inner,
                cx + math.cos(angle + sweep) * outer,
                cy + math.sin(angle + sweep) * outer,
                2,
                TWIG if i % 3 else TWIG_DARK,
                alpha=215,
                shade=dark_shade,
            )
        c.ellipse(cx, cy, radius * 0.36, radius * 0.32, TWIG_DARK, alpha=120, shade=None)

    small_tumbleweed(438, 744, 54, seed + 1)
    small_tumbleweed(772, 770, 38, seed + 2)
    small_tumbleweed(654, 690, 26, seed + 3)

    for x, y in seeded_points(seed + 4, 180, 0, 1024, 650, 940):
        if noise2(x, y, seed + 5) > 0.76:
            c.line(x, y, x + 5, y - 12, 2, CACTUS_LIGHT, alpha=140, shade=None)
        else:
            c.ellipse(x, y, 3, 2, BONE_DARK, alpha=120, shade=None)

    # Weathered cow skull half-buried in the near sand.
    c.ellipse(560, 762, 118, 26, SKULL_SHADOW, alpha=120, shade=None)
    c.line(504, 692, 432, 650, 18, BONE_DARK, shade=dark_shade)
    c.line(432, 650, 352, 670, 14, BONE, shade=bright_shade)
    c.line(352, 670, 318, 698, 9, BONE_DARK, shade=dark_shade)
    c.line(616, 692, 688, 650, 18, BONE_DARK, shade=dark_shade)
    c.line(688, 650, 768, 670, 14, BONE, shade=bright_shade)
    c.line(768, 670, 802, 698, 9, BONE_DARK, shade=dark_shade)
    c.ellipse(560, 708, 78, 52, BONE, shade=bright_shade)
    c.fill_polygon(
        [(518, 744), (602, 744), (594, 786), (560, 800), (526, 786)],
        BONE, shade=bright_shade,
    )
    c.ellipse(530, 704, 21, 17, SKULL_SHADOW, shade=None)
    c.ellipse(590, 704, 21, 17, SKULL_SHADOW, shade=None)
    c.fill_polygon([(544, 762), (576, 762), (560, 784)], SKULL_SHADOW, shade=None)
    for x in range(538, 584, 10):
        c.line(x, 786, x, 798, 3, BONE_DARK, shade=None)
    c.line(498, 674, 522, 686, 4, BONE_DARK, alpha=180, shade=None)
    c.line(520, 736, 510, 752, 3, BONE_DARK, alpha=170, shade=None)
    c.line(624, 728, 638, 740, 4, BONE_DARK, alpha=160, shade=None)


def draw_aboot_boot(c: Canvas, seed: int) -> None:
    """A weathered cowboy boot, read clearly at menu-icon size."""
    # Heel and sole first so the leather overlaps them.
    c.rect(298, 790, 588, 34, SOLE, shade=dark_shade)
    c.rect(298, 812, 132, 54, SOLE, shade=dark_shade)
    c.line(300, 796, 872, 796, 8, LEATHER_LIGHT, alpha=180, shade=bright_shade)

    # Upright shaft and the foot/vamp that grows out of it.
    c.fill_polygon(
        [(312, 172), (508, 172), (528, 600), (300, 600)],
        LEATHER,
        shade=bright_shade,
    )
    c.fill_polygon(
        [(300, 552), (528, 552), (648, 606), (824, 676),
         (884, 722), (884, 774), (820, 796), (300, 796)],
        LEATHER_LIGHT,
        shade=light_shade,
    )
    c.ellipse(822, 734, 62, 58, LEATHER, shade=bright_shade)
    c.ellipse(822, 730, 44, 40, LEATHER_LIGHT, alpha=110, shade=bright_shade)

    # Cuff, dark opening, and the two pull straps.
    c.rect(292, 146, 236, 52, LEATHER_DARK, shade=dark_shade)
    c.ellipse(410, 164, 118, 30, VOID, shade=None)
    c.ellipse(410, 170, 96, 20, CHARCOAL, shade=None)
    c.rect(326, 96, 30, 78, LEATHER_DARK, shade=dark_shade)
    c.rect(464, 96, 30, 78, LEATHER_DARK, shade=dark_shade)
    c.line(332, 104, 350, 104, 4, STITCH, alpha=150, shade=None)
    c.line(470, 104, 488, 104, 4, STITCH, alpha=150, shade=None)

    # Brass spur and rowel at the heel.
    c.line(304, 704, 198, 704, 22, SILVER, shade=bright_shade)
    c.star(166, 704, 56, 22, 8, BRASS, shade=bright_shade)
    c.ellipse(166, 704, 16, 16, LEATHER_DARK, shade=dark_shade)

    # Saddle stitching and a small brass filigree plaque.
    for y in range(220, 548, 30):
        c.line(330, y, 352, y + 4, 4, STITCH, alpha=190, shade=None)
        c.line(484, y, 506, y + 4, 4, STITCH, alpha=190, shade=None)
    for x in range(360, 820, 34):
        c.line(x, 626 + int(noise2(x, 41, seed) * 8), x + 14, 638, 4,
               STITCH, alpha=160, shade=None)
    c.rect(368, 300, 92, 92, LEATHER_DARK, alpha=200, shade=dark_shade)
    c.star(414, 346, 34, 14, 6, BRASS, shade=bright_shade)
    c.ellipse(414, 346, 9, 9, LEATHER_DARK, shade=dark_shade)

    # Scuffs catch the upper-left key light.
    for i in range(26):
        x = 330 + int(noise2(i, 51, seed) * 460)
        y = 210 + int(noise2(i, 52, seed) * 520)
        c.line(x, y, x + 12, y - 4, 3, STITCH if i % 4 else LEATHER_DARK,
               alpha=110, shade=None)


def draw_brimstone_scorpion(c: Canvas, seed: int) -> None:
    """Ember-shelled desert scorpion with curved glowing stinger tail."""
    c.ellipse(500, 620, 178, 92, CHARCOAL, shade=dark_shade)
    c.ellipse(500, 608, 152, 72, RUST, shade=bright_shade)
    # Segmented tail arching up with ember stinger
    tail = [(340, 580), (260, 460), (290, 310), (420, 220), (540, 240)]
    for i in range(len(tail) - 1):
        c.line(tail[i][0], tail[i][1], tail[i + 1][0], tail[i + 1][1], 56 - i * 8, CHARCOAL, shade=dark_shade)
        c.ellipse(tail[i][0], tail[i][1], 32 - i * 4, 24 - i * 3, RUST, shade=bright_shade)
    c.ellipse(558, 252, 26, 18, (255, 168, 52), shade=bright_shade)
    # Front pincers & legs
    c.line(620, 590, 760, 500, 32, CHARCOAL, shade=dark_shade)
    c.ellipse(790, 480, 52, 34, RUST, shade=bright_shade)
    c.line(620, 650, 770, 690, 30, CHARCOAL, shade=dark_shade)
    c.ellipse(800, 700, 48, 30, RUST, shade=bright_shade)
    for i in range(4):
        lx = 410 + i * 52
        c.line(lx, 680, lx - 28, 790, 18, CHARCOAL, shade=dark_shade)


def draw_cinder_coyote(c: Canvas, seed: int) -> None:
    """Ash-furred spectral coyote with smoldering amber eyes."""
    c.ellipse(510, 590, 210, 96, CHARCOAL, shade=dark_shade)
    c.ellipse(520, 576, 182, 74, (96, 86, 82), shade=light_shade)
    # Head, pointed ears, snout
    c.ellipse(710, 460, 86, 70, (82, 74, 72), shade=bright_shade)
    c.fill_polygon([(666, 404), (692, 290), (734, 404)], CHARCOAL, shade=dark_shade)
    c.fill_polygon([(728, 404), (766, 300), (788, 412)], CHARCOAL, shade=dark_shade)
    c.fill_polygon([(756, 456), (868, 488), (760, 520)], (96, 86, 82), shade=bright_shade)
    c.ellipse(748, 452, 16, 11, (255, 152, 42), shade=bright_shade)
    # Four lean legs & smoky tail
    for lx in (380, 450, 580, 648):
        c.line(lx, 650, lx + (18 if lx > 500 else -18), 840, 28, CHARCOAL, shade=dark_shade)
    c.line(316, 566, 194, 490, 42, (112, 98, 92), shade=light_shade)


def draw_clockwork_bandit(c: Canvas, seed: int) -> None:
    """Brass-and-bone outlaw automaton with cogwheel chest and twin irons."""
    # Legs
    c.line(450, 620, 420, 860, 44, CHARCOAL, shade=dark_shade)
    c.line(574, 620, 604, 860, 44, CHARCOAL, shade=dark_shade)
    # Brass-armored torso & duster
    c.rect(404, 380, 216, 260, LEATHER_DARK, shade=dark_shade)
    c.rect(428, 402, 168, 180, BRASS, shade=bright_shade)
    c.star(512, 492, 62, 34, 8, CHARCOAL, shade=dark_shade)
    c.ellipse(512, 492, 22, 22, RUST, shade=bright_shade)
    # Skull-visor head + bowler/bandit hat
    c.ellipse(512, 300, 74, 78, BONE, shade=bright_shade)
    c.rect(456, 284, 112, 26, CHARCOAL, shade=None)
    c.ellipse(486, 297, 12, 8, (255, 116, 42), shade=None)
    c.ellipse(538, 297, 12, 8, (255, 116, 42), shade=None)
    c.ellipse(512, 232, 142, 28, CHARCOAL, shade=dark_shade)
    c.rect(442, 150, 140, 82, CHARCOAL, shade=dark_shade)
    # Outstretched arms with pistols
    c.line(600, 440, 760, 430, 34, BRASS, shade=bright_shade)
    c.rect(748, 412, 96, 24, SILVER, shade=bright_shade)


def draw_ash_revenant(c: Canvas, seed: int) -> None:
    """Hooded frontier wraith carrying a pale green ghost lantern."""
    # Tattered floating cloak
    c.fill_polygon(
        [(512, 180), (670, 340), (710, 820), (590, 760), (512, 860), (430, 760), (314, 820), (354, 340)],
        CHARCOAL,
        shade=dark_shade,
    )
    c.fill_polygon([(512, 220), (610, 360), (620, 720), (404, 720), (414, 360)], (64, 62, 74), shade=light_shade)
    # Hollow hood & glowing eyes
    c.ellipse(512, 292, 72, 78, VOID, shade=None)
    c.ellipse(486, 292, 14, 10, (132, 244, 182), shade=None)
    c.ellipse(538, 292, 14, 10, (132, 244, 182), shade=None)
    # Brass lantern glowing spectral green
    c.line(610, 450, 740, 490, 26, CHARCOAL, shade=dark_shade)
    c.ellipse(760, 560, 74, 74, (124, 242, 178), alpha=96, shade=None)
    c.rect(728, 514, 64, 92, BRASS, shade=bright_shade)
    c.ellipse(760, 560, 24, 30, (190, 255, 220), shade=None)


def draw_ironjaw(c: Canvas, seed: int) -> None:
    """Level 3 Boss: Cursed clockwork locomotive steed with furnace ribs."""
    # Heavy boiler body
    c.ellipse(490, 540, 290, 170, CHARCOAL, shade=dark_shade)
    c.rect(240, 410, 480, 230, (62, 56, 58), shade=dark_shade)
    c.rect(260, 430, 440, 40, BRASS, shade=bright_shade)
    # Glowing furnace grate
    c.rect(350, 510, 240, 88, (242, 128, 38), shade=bright_shade)
    for gx in range(370, 590, 32):
        c.line(gx, 506, gx, 604, 10, CHARCOAL, shade=None)
    # Iron bull-head cowcatcher & smokestack
    c.rect(580, 210, 96, 210, CHARCOAL, shade=dark_shade)
    c.rect(562, 196, 132, 34, BRASS, shade=bright_shade)
    c.fill_polygon([(700, 420), (880, 510), (840, 680), (690, 640)], SILVER, shade=bright_shade)
    c.ellipse(772, 504, 24, 18, (255, 184, 52), shade=None)
    # Giant spoked iron wheels
    for wx in (330, 550, 730):
        c.ellipse(wx, 748, 86, 86, CHARCOAL, shade=dark_shade)
        c.ellipse(wx, 748, 62, 62, RUST, shade=bright_shade)
        c.ellipse(wx, 748, 22, 22, BRASS, shade=bright_shade)


def draw_el_vesper(c: Canvas, seed: int) -> None:
    """Level 4 Boss: Cathedral Bell-Wraith Gunslinger draped in crimson & brass."""
    # Great cathedral bell silhouette as mantle
    c.fill_polygon(
        [(512, 150), (680, 260), (770, 780), (254, 780), (344, 260)],
        (78, 26, 28),
        shade=dark_shade,
    )
    c.fill_polygon([(512, 220), (630, 320), (680, 740), (344, 740), (394, 320)], BRASS, alpha=165, shade=bright_shade)
    # Crowned skull head
    c.ellipse(512, 290, 88, 92, BONE, shade=bright_shade)
    c.star(512, 190, 76, 36, 7, BRASS, shade=bright_shade)
    c.ellipse(478, 288, 18, 14, (255, 84, 48), shade=None)
    c.ellipse(546, 288, 18, 14, (255, 84, 48), shade=None)
    # Dual gilded revolvers
    c.line(330, 480, 170, 440, 38, BRASS, shade=bright_shade)
    c.line(694, 480, 854, 440, 38, BRASS, shade=bright_shade)
    c.ellipse(512, 810, 62, 42, BRASS, shade=bright_shade)


def draw_pale_marshal(c: Canvas, seed: int) -> None:
    """Level 5 Finale Boss: Colossal gilded skeleton warlord in cathedral armor."""
    # Sweeping pale cape & armored pauldrons
    c.fill_polygon(
        [(512, 220), (790, 340), (860, 880), (164, 880), (234, 340)],
        (46, 40, 48),
        shade=dark_shade,
    )
    c.rect(340, 330, 344, 390, BONE_DARK, shade=dark_shade)
    c.ellipse(340, 360, 96, 68, BRASS, shade=bright_shade)
    c.ellipse(684, 360, 96, 68, BRASS, shade=bright_shade)
    # Giant silver-and-gold marshal star on breastplate
    c.star(512, 490, 108, 46, 6, SILVER, shade=bright_shade)
    c.ellipse(512, 490, 32, 32, BRASS, shade=bright_shade)
    # Towering skull & grand marshal hat
    c.ellipse(512, 240, 92, 98, BONE, shade=bright_shade)
    c.ellipse(474, 236, 20, 16, VOID, shade=None)
    c.ellipse(550, 236, 20, 16, VOID, shade=None)
    c.ellipse(474, 236, 8, 8, (168, 244, 255), shade=None)
    c.ellipse(550, 236, 8, 8, (168, 244, 255), shade=None)
    c.ellipse(512, 162, 210, 36, CHARCOAL, shade=dark_shade)
    c.rect(412, 74, 200, 92, CHARCOAL, shade=dark_shade)
    c.rect(412, 134, 200, 20, BRASS, shade=bright_shade)


def draw_obsidian_rattler(c: Canvas, seed: int) -> None:
    """Volcanic-glass desert rattlesnake with ember seams and brass rattle."""
    for i in range(42):
        t = i / 41.0
        angle = -math.pi * 0.4 + t * math.pi * 3.1
        rad = 240 - t * 140
        cx = 512 + math.cos(angle) * rad
        cy = 620 + math.sin(angle) * rad * 0.6
        c.ellipse(cx, cy, 42 - t * 18, 34 - t * 14, CHARCOAL, shade=dark_shade)
        if i % 4 == 0:
            c.ellipse(cx, cy, 18 - t * 8, 12 - t * 5, (242, 112, 34), shade=bright_shade)
    c.ellipse(500, 340, 74, 52, CHARCOAL, shade=dark_shade)
    c.ellipse(522, 330, 14, 10, (255, 168, 42), shade=None)
    for i in range(5):
        c.ellipse(710 + i * 24, 540 - i * 16, 16, 14, BRASS, shade=bright_shade)


def draw_lantern_jackal(c: Canvas, seed: int) -> None:
    """Sleek desert jackal carrying a glowing brass miner lantern."""
    c.ellipse(490, 580, 195, 88, (64, 52, 58), shade=dark_shade)
    c.ellipse(685, 450, 78, 64, (74, 60, 66), shade=bright_shade)
    c.fill_polygon([(646, 396), (674, 270), (710, 396)], CHARCOAL, shade=dark_shade)
    c.fill_polygon([(706, 396), (748, 278), (766, 404)], CHARCOAL, shade=dark_shade)
    c.ellipse(724, 444, 14, 10, (255, 196, 56), shade=None)
    for lx in (370, 445, 565, 635):
        c.line(lx, 640, lx + (14 if lx > 500 else -14), 835, 24, CHARCOAL, shade=dark_shade)
    c.ellipse(815, 520, 62, 62, (255, 196, 68), alpha=96, shade=None)
    c.rect(786, 480, 58, 82, BRASS, shade=bright_shade)
    c.ellipse(815, 520, 22, 26, (255, 238, 168), shade=None)


def draw_phantom_outlaw(c: Canvas, seed: int) -> None:
    """Spectral crimson-duster gunslinger with hollow ember eyes."""
    c.fill_polygon(
        [(512, 240), (690, 380), (740, 860), (590, 790), (512, 870), (434, 790), (284, 860), (334, 380)],
        (108, 28, 34),
        shade=dark_shade,
    )
    c.ellipse(512, 290, 76, 80, VOID, shade=None)
    c.ellipse(484, 286, 14, 10, (255, 128, 72), shade=None)
    c.ellipse(540, 286, 14, 10, (255, 128, 72), shade=None)
    c.ellipse(512, 224, 168, 30, CHARCOAL, shade=dark_shade)
    c.rect(436, 140, 152, 86, CHARCOAL, shade=dark_shade)
    c.line(620, 460, 800, 450, 28, SILVER, shade=bright_shade)
    c.line(404, 460, 224, 450, 28, SILVER, shade=bright_shade)


def draw_brimstone_drake(c: Canvas, seed: int) -> None:
    """Winged desert fire-lizard with charred ember scales and molten horns."""
    c.fill_polygon([(460, 480), (190, 250), (260, 560)], (142, 42, 26), shade=dark_shade)
    c.fill_polygon([(564, 480), (834, 250), (764, 560)], (142, 42, 26), shade=dark_shade)
    c.ellipse(512, 560, 154, 118, CHARCOAL, shade=dark_shade)
    c.ellipse(512, 540, 118, 86, RUST, shade=bright_shade)
    c.ellipse(512, 368, 82, 74, CHARCOAL, shade=dark_shade)
    c.fill_polygon([(452, 320), (410, 200), (484, 308)], (255, 146, 36), shade=bright_shade)
    c.fill_polygon([(572, 320), (614, 200), (540, 308)], (255, 146, 36), shade=bright_shade)
    c.ellipse(484, 366, 15, 11, (255, 208, 62), shade=None)
    c.ellipse(540, 366, 15, 11, (255, 208, 62), shade=None)


def draw_big_red(c: Canvas, seed: int) -> None:
    """Level 6 Boss: Towering crimson quarry bull-golem with brass furnace horns."""
    c.ellipse(512, 560, 260, 220, (148, 28, 24), shade=dark_shade)
    c.ellipse(512, 520, 210, 170, (192, 46, 34), shade=bright_shade)
    c.rect(390, 470, 244, 110, (255, 138, 36), shade=bright_shade)
    for gx in range(414, 620, 36):
        c.line(gx, 466, gx, 584, 12, CHARCOAL, shade=None)
    # Massive bull head + curved brass horns
    c.ellipse(512, 300, 116, 102, (168, 34, 28), shade=dark_shade)
    c.line(412, 260, 240, 160, 42, BRASS, shade=bright_shade)
    c.line(612, 260, 784, 160, 42, BRASS, shade=bright_shade)
    c.ellipse(470, 296, 22, 16, (255, 218, 66), shade=None)
    c.ellipse(554, 296, 22, 16, (255, 218, 66), shade=None)
    for lx in (350, 674):
        c.rect(lx - 52, 680, 104, 180, (112, 22, 20), shade=dark_shade)


def draw_sunless_warden(c: Canvas, seed: int) -> None:
    """Level 7 Finale Boss: Eclipse-crowned frontier arch-sentinel with brass halo."""
    # Blazing eclipse halo
    c.ellipse(512, 270, 230, 230, (255, 152, 38), alpha=96, shade=None)
    c.star(512, 270, 210, 140, 12, BRASS, shade=bright_shade)
    c.ellipse(512, 270, 116, 116, VOID, shade=None)
    # Obsidian cathedral armor + twin cannon arms
    c.fill_polygon(
        [(512, 290), (770, 380), (830, 880), (194, 880), (254, 380)],
        CHARCOAL,
        shade=dark_shade,
    )
    c.rect(356, 360, 312, 340, (44, 36, 48), shade=dark_shade)
    c.star(512, 510, 96, 42, 8, BRASS, shade=bright_shade)
    c.ellipse(476, 268, 20, 14, (255, 96, 42), shade=None)
    c.ellipse(548, 268, 20, 14, (255, 96, 42), shade=None)
    c.rect(140, 440, 210, 64, SILVER, shade=bright_shade)
    c.rect(674, 440, 210, 64, SILVER, shade=bright_shade)


RENDERERS: dict[str, Callable[[Canvas, int], None]] = {
    "player.skully": draw_skully,
    "sidekick.macaroni": draw_macaroni,
    "enemy.sand_rat": draw_sand_rat,
    "enemy.sneklet": draw_sneklet,
    "environment.tumbleweed": draw_tumbleweed,
    "ui.main_menu_background": draw_main_menu_background,
    "ui.aboot_boot": draw_aboot_boot,
    "enemy.dust_devil": draw_dust_devil,
    "enemy.grave_hound": draw_grave_hound,
    "enemy.cactus_goolem": draw_cactus_goolem,
    "enemy.gilded_vulture": draw_gilded_vulture,
    "enemy.brimstone_scorpion": draw_brimstone_scorpion,
    "enemy.cinder_coyote": draw_cinder_coyote,
    "enemy.clockwork_bandit": draw_clockwork_bandit,
    "enemy.ash_revenant": draw_ash_revenant,
    "enemy.obsidian_rattler": draw_obsidian_rattler,
    "enemy.lantern_jackal": draw_lantern_jackal,
    "enemy.phantom_outlaw": draw_phantom_outlaw,
    "enemy.brimstone_drake": draw_brimstone_drake,
    "boss.snek": draw_snek,
    "boss.hooch": draw_hooch,
    "boss.ironjaw": draw_ironjaw,
    "boss.el_vesper": draw_el_vesper,
    "boss.pale_marshal": draw_pale_marshal,
    "boss.big_red": draw_big_red,
    "boss.sunless_warden": draw_sunless_warden,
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
