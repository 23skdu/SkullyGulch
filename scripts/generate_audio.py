#!/usr/bin/env python3
"""Deterministic, stdlib-only CC0 SFX generator for Skully Gulch.

Synthesizes crisp Western/Gothic one-shot WAV files (16-bit PCM, 22050 Hz)
so the project ships with audible gunshots, dry-fire clicks, reloads, hits,
and UI clicks without external binary dependencies.
"""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 22050


def _write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for sample in samples:
            clamped = max(-1.0, min(1.0, sample))
            frames.extend(struct.pack("<h", int(clamped * 32767.0)))
        wav.writeframes(bytes(frames))


def _gunshot(duration: float, decay: float, punch_hz: float, seed: int) -> list[float]:
    rng = random.Random(seed)
    count = int(SAMPLE_RATE * duration)
    out: list[float] = []
    for i in range(count):
        t = i / SAMPLE_RATE
        env = math.exp(-t * decay)
        noise = rng.uniform(-1.0, 1.0)
        boom = math.sin(2.0 * math.pi * punch_hz * t * math.exp(-t * 6.0))
        out.append((noise * 0.68 + boom * 0.52) * env * 0.85)
    return out


def _metallic_click(duration: float, freq_a: float, freq_b: float, seed: int) -> list[float]:
    rng = random.Random(seed)
    count = int(SAMPLE_RATE * duration)
    out: list[float] = []
    for i in range(count):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 48.0)
        ping = math.sin(2.0 * math.pi * freq_a * t) * 0.55 + math.sin(2.0 * math.pi * freq_b * t) * 0.35
        snap = rng.uniform(-0.25, 0.25) * math.exp(-t * 95.0)
        out.append((ping + snap) * env * 0.8)
    return out


def _reload_sequence(clicks: int, spacing: float, base_hz: float, seed: int) -> list[float]:
    total = int(SAMPLE_RATE * (clicks * spacing + 0.08))
    out = [0.0] * total
    for idx in range(clicks):
        offset = int(idx * spacing * SAMPLE_RATE)
        click = _metallic_click(0.06, base_hz + idx * 140.0, base_hz * 1.9, seed + idx)
        for j, val in enumerate(click):
            if offset + j < total:
                out[offset + j] += val
    return out


def generate_all(audio_dir: Path) -> list[Path]:
    specs: dict[str, list[float]] = {
        "sfx_gunshot_pistol.wav": _gunshot(0.22, 16.0, 165.0, 101),
        "sfx_gunshot_rifle.wav": _gunshot(0.18, 20.0, 210.0, 202),
        "sfx_gunshot_gatling.wav": _gunshot(0.11, 28.0, 260.0, 303),
        "sfx_dry_fire.wav": _metallic_click(0.08, 1850.0, 3420.0, 404),
        "sfx_reload_start.wav": _reload_sequence(3, 0.07, 920.0, 505),
        "sfx_reload_finish.wav": _metallic_click(0.10, 1320.0, 2640.0, 606),
        "sfx_hit_impact.wav": _gunshot(0.12, 26.0, 110.0, 707),
        "sfx_ui_click.wav": _metallic_click(0.05, 1480.0, 2220.0, 808),
    }
    written: list[Path] = []
    for filename, samples in specs.items():
        target = audio_dir / filename
        _write_wav(target, samples)
        written.append(target)
    return written


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    files = generate_all(root / "assets" / "audio")
    print(f"generate_audio: wrote {len(files)} CC0 WAV assets")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

