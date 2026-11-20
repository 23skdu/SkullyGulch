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


def _plucked_note(freq: float, duration: float, amp: float) -> list[float]:
    count = int(SAMPLE_RATE * duration)
    out: list[float] = []
    for i in range(count):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 3.8) * min(1.0, t / 0.008)
        # Twangy spaghetti-western baritone guitar harmonics
        val = (
            math.sin(2.0 * math.pi * freq * t) * 0.55
            + math.sin(2.0 * math.pi * freq * 2.0 * t) * 0.30 * math.exp(-t * 2.0)
            + math.sin(2.0 * math.pi * freq * 3.0 * t) * 0.18 * math.exp(-t * 4.0)
            + math.sin(2.0 * math.pi * freq * 4.0 * t) * 0.09 * math.exp(-t * 6.0)
        )
        out.append(val * env * amp)
    return out


def _cowboy_intro_music() -> list[float]:
    """Synthesize a ~9.6s looping spaghetti-western cowboy intro theme with canyon reverb."""
    bpm = 100.0
    beat = 60.0 / bpm  # 0.6s per beat, 16 beats = 9.6s
    total_samples = int(SAMPLE_RATE * beat * 16.0)
    dry = [0.0] * total_samples

    def add_at(start_beat: float, buf: list[float]) -> None:
        offset = int(start_beat * beat * SAMPLE_RATE)
        for j, v in enumerate(buf):
            idx = (offset + j) % total_samples
            dry[idx] += v

    # D minor spaghetti-western twangy guitar arpeggio & bass (Dm -> Bb -> C -> A7)
    guitar_notes = [
        # Bar 1 (Dm)
        (0.0, 146.83, 1.1, 0.34), (0.5, 220.00, 0.7, 0.24), (1.0, 293.66, 0.8, 0.26),
        (1.5, 349.23, 0.7, 0.24), (2.0, 293.66, 0.9, 0.28), (3.0, 220.00, 0.8, 0.24),
        # Bar 2 (Bb)
        (4.0, 116.54, 1.1, 0.34), (4.5, 174.61, 0.7, 0.24), (5.0, 233.08, 0.8, 0.26),
        (5.5, 293.66, 0.7, 0.24), (6.0, 233.08, 0.9, 0.28), (7.0, 174.61, 0.8, 0.24),
        # Bar 3 (C)
        (8.0, 130.81, 1.1, 0.34), (8.5, 196.00, 0.7, 0.24), (9.0, 261.63, 0.8, 0.26),
        (9.5, 329.63, 0.7, 0.24), (10.0, 261.63, 0.9, 0.28), (11.0, 196.00, 0.8, 0.24),
        # Bar 4 (A7 western turnaround)
        (12.0, 110.00, 1.1, 0.34), (12.5, 164.81, 0.7, 0.24), (13.0, 220.00, 0.8, 0.26),
        (13.5, 277.18, 0.7, 0.25), (14.0, 329.63, 0.9, 0.28), (15.0, 220.00, 0.9, 0.26),
    ]
    for b_start, freq, dur, amp in guitar_notes:
        add_at(b_start, _plucked_note(freq, dur, amp))

    # Haunting desert whistle lead (vibrato sine)
    whistle_melody = [
        (0.5, 587.33, 1.4), (2.0, 698.46, 0.9), (3.0, 659.25, 0.9),
        (4.5, 587.33, 1.4), (6.0, 523.25, 1.4),
        (8.5, 523.25, 1.2), (10.0, 587.33, 1.3),
        (12.5, 554.37, 1.4), (14.2, 440.00, 1.4),
    ]
    for b_start, freq, dur in whistle_melody:
        count = int(SAMPLE_RATE * dur * beat)
        buf: list[float] = []
        for i in range(count):
            t = i / SAMPLE_RATE
            env = min(1.0, t / 0.08) * min(1.0, (count - i) / (SAMPLE_RATE * 0.12))
            vib = 1.0 + 0.012 * math.sin(2.0 * math.pi * 5.2 * t)
            buf.append(math.sin(2.0 * math.pi * freq * vib * t) * env * 0.16)
        add_at(b_start, buf)

    # Distant Gothic mission bell toll on beat 0 and beat 8
    for bell_beat in (0.0, 8.0):
        count = int(SAMPLE_RATE * 2.2)
        bell = [
            (math.sin(2.0 * math.pi * 293.66 * (i / SAMPLE_RATE)) * 0.14
             + math.sin(2.0 * math.pi * 587.33 * (i / SAMPLE_RATE)) * 0.08
             + math.sin(2.0 * math.pi * 880.00 * (i / SAMPLE_RATE)) * 0.05)
            * math.exp(-(i / SAMPLE_RATE) * 1.9)
            for i in range(count)
        ]
        add_at(bell_beat, bell)

    # Multi-tap desert canyon reverb (wrapped cleanly so the loop is seamless)
    wet = list(dry)
    taps = ((0.17, 0.36), (0.31, 0.25), (0.49, 0.17), (0.71, 0.11))
    for delay_s, gain in taps:
        shift = int(delay_s * SAMPLE_RATE)
        for i in range(total_samples):
            wet[i] += dry[(i - shift) % total_samples] * gain

    peak = max(1.0, max(abs(x) for x in wet))
    return [x / peak * 0.85 for x in wet]


def _whip_crack(seed: int) -> list[float]:
    rng = random.Random(seed)
    count = int(SAMPLE_RATE * 0.22)
    out: list[float] = []
    for i in range(count):
        t = i / SAMPLE_RATE
        whoosh = math.sin(2.0 * math.pi * (280.0 + t * 900.0) * t) * 0.25 * math.exp(-t * 10.0)
        crack = 0.0
        if 0.09 <= t <= 0.14:
            crack = rng.uniform(-1.0, 1.0) * math.exp(-(t - 0.09) * 85.0) * 0.95
        out.append(whoosh + crack)
    return out


def _blade_slash(seed: int) -> list[float]:
    rng = random.Random(seed)
    count = int(SAMPLE_RATE * 0.16)
    out: list[float] = []
    for i in range(count):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 18.0)
        shing = math.sin(2.0 * math.pi * (1600.0 - t * 4200.0) * t) * 0.35
        air = rng.uniform(-0.4, 0.4) * env
        out.append((shing + air) * env)
    return out


def _tequila_gulp(seed: int) -> list[float]:
    count = int(SAMPLE_RATE * 0.30)
    out: list[float] = []
    for i in range(count):
        t = i / SAMPLE_RATE
        env = math.sin(math.pi * min(1.0, t / 0.30))
        glug = math.sin(2.0 * math.pi * (210.0 + math.sin(t * 42.0) * 65.0) * t)
        out.append(glug * env * 0.45)
    return out


def _scene_music_track(
    bpm: float,
    root_hz: float,
    melody_semitones: tuple[int | None, ...],
    bass_semitones: tuple[int, ...],
    bell_every: int,
    seed: int,
    dark_drone: bool = False,
) -> list[float]:
    """Generate a distinct, loopable 8-beat spaghetti-western Gothic theme."""
    rng = random.Random(seed)
    beat_s = 60.0 / bpm
    total_beats = 8
    total_samples = int(SAMPLE_RATE * beat_s * total_beats)
    dry = [0.0] * total_samples

    def semi_to_hz(semi: int) -> float:
        return root_hz * (2.0 ** (semi / 12.0))

    def add_at(start_beat: float, buf: list[float]) -> None:
        offset = int(start_beat * beat_s * SAMPLE_RATE)
        for idx, val in enumerate(buf):
            pos = (offset + idx) % total_samples
            dry[pos] += val

    # Bass pulse or eerie interior drone
    for b in range(total_beats):
        hz = semi_to_hz(bass_semitones[b % len(bass_semitones)])
        dur = beat_s * (1.2 if dark_drone else 0.72)
        count = int(SAMPLE_RATE * dur)
        decay = 1.6 if dark_drone else 4.8
        buf = [
            (
                math.sin(2.0 * math.pi * hz * (i / SAMPLE_RATE)) * 0.34
                + math.sin(2.0 * math.pi * hz * 2.0 * (i / SAMPLE_RATE)) * (0.14 if dark_drone else 0.08)
            )
            * math.exp(-(i / SAMPLE_RATE) * decay)
            for i in range(count)
        ]
        add_at(float(b), buf)
        if not dark_drone:
            # Dusty trail clip-clop percussion
            perc_n = int(SAMPLE_RATE * 0.045)
            perc = [
                rng.uniform(-1.0, 1.0) * math.exp(-(i / SAMPLE_RATE) * 75.0) * 0.14
                for i in range(perc_n)
            ]
            add_at(b + 0.5, perc)

    # Distinct Western twang / whistle melody (half-beat steps)
    for step, semi in enumerate(melody_semitones):
        if semi is None:
            continue
        hz = semi_to_hz(semi)
        dur = beat_s * 0.85
        count = int(SAMPLE_RATE * dur)
        buf = [
            (
                math.sin(2.0 * math.pi * hz * (i / SAMPLE_RATE)) * 0.24
                + math.sin(2.0 * math.pi * hz * 2.0 * (i / SAMPLE_RATE)) * 0.10
                + math.sin(2.0 * math.pi * hz * 3.0 * (i / SAMPLE_RATE)) * 0.04
            )
            * min(1.0, (i / SAMPLE_RATE) / 0.012)
            * math.exp(-(i / SAMPLE_RATE) * 5.2)
            for i in range(count)
        ]
        add_at(step * 0.5, buf)

    # Optional Gothic mission bell accent
    if bell_every > 0:
        for b in range(0, total_beats, bell_every):
            bell_hz = root_hz * 2.0
            count = int(SAMPLE_RATE * 1.4)
            bell = [
                (
                    math.sin(2.0 * math.pi * bell_hz * (i / SAMPLE_RATE)) * 0.12
                    + math.sin(2.0 * math.pi * bell_hz * 2.0 * (i / SAMPLE_RATE)) * 0.06
                )
                * math.exp(-(i / SAMPLE_RATE) * 2.2)
                for i in range(count)
            ]
            add_at(float(b), bell)

    # Wrap-around desert canyon reverb
    wet = list(dry)
    for delay_s, gain in ((0.16, 0.30), (0.31, 0.18)):
        shift = int(delay_s * SAMPLE_RATE)
        for i in range(total_samples):
            wet[i] += dry[(i - shift) % total_samples] * gain

    peak = max(1.0, max(abs(x) for x in wet))
    return [x / peak * 0.80 for x in wet]


def _macaroni_purr(seed: int) -> list[float]:
    count = int(SAMPLE_RATE * 0.55)
    out: list[float] = []
    for i in range(count):
        t = i / SAMPLE_RATE
        env = math.sin(math.pi * min(1.0, t / 0.55))
        rumble = math.sin(2.0 * math.pi * 26.0 * t) * 0.55 + math.sin(2.0 * math.pi * 52.0 * t) * 0.30
        buzz = math.sin(2.0 * math.pi * 112.0 * t) * (0.5 + 0.5 * math.sin(2.0 * math.pi * 24.0 * t)) * 0.25
        out.append((rumble + buzz) * env * 0.55)
    return out


def _macaroni_chirp(seed: int) -> list[float]:
    count = int(SAMPLE_RATE * 0.24)
    out: list[float] = []
    for i in range(count):
        t = i / SAMPLE_RATE
        env = math.sin(math.pi * min(1.0, t / 0.24))
        freq = 540.0 + 480.0 * (t / 0.24) + math.sin(t * 95.0) * 38.0
        tone = math.sin(2.0 * math.pi * freq * t) * 0.5 + math.sin(4.0 * math.pi * freq * t) * 0.2
        out.append(tone * env * 0.55)
    return out


def _macaroni_mrrp(seed: int) -> list[float]:
    count = int(SAMPLE_RATE * 0.32)
    out: list[float] = []
    for i in range(count):
        t = i / SAMPLE_RATE
        env = math.sin(math.pi * min(1.0, t / 0.32))
        trill = 1.0 + 0.25 * math.sin(2.0 * math.pi * 32.0 * t)
        freq = (360.0 + 340.0 * (t / 0.32)) * trill
        out.append(math.sin(2.0 * math.pi * freq * t) * env * 0.50)
    return out


def _macaroni_play_yowl(seed: int) -> list[float]:
    count = int(SAMPLE_RATE * 0.34)
    out: list[float] = []
    for i in range(count):
        t = i / SAMPLE_RATE
        env = math.sin(math.pi * min(1.0, t / 0.34))
        freq = 620.0 + math.sin(t * 24.0) * 165.0
        tone = math.sin(2.0 * math.pi * freq * t) * 0.45 + math.sin(3.0 * math.pi * freq * t) * 0.18
        out.append(tone * env * 0.55)
    return out


def generate_all(audio_dir: Path) -> list[Path]:
    specs: dict[str, list[float]] = {
        "sfx_gunshot_pistol.wav": _gunshot(0.22, 16.0, 165.0, 101),
        "sfx_gunshot_rifle.wav": _gunshot(0.18, 20.0, 210.0, 202),
        "sfx_gunshot_gatling.wav": _gunshot(0.11, 28.0, 260.0, 303),
        "sfx_gunshot_shotgun.wav": _gunshot(0.36, 9.0, 92.0, 909),
        "sfx_dynamite_boom.wav": _gunshot(0.65, 5.5, 58.0, 1010),
        "sfx_whip_crack.wav": _whip_crack(1111),
        "sfx_knife_throw.wav": _blade_slash(1212),
        "sfx_tequila_gulp.wav": _tequila_gulp(1313),
        "sfx_macaroni_purr.wav": _macaroni_purr(1414),
        "sfx_macaroni_chirp.wav": _macaroni_chirp(1515),
        "sfx_macaroni_mrrp.wav": _macaroni_mrrp(1616),
        "sfx_macaroni_play_yowl.wav": _macaroni_play_yowl(1717),
        "sfx_dry_fire.wav": _metallic_click(0.08, 1850.0, 3420.0, 404),
        "sfx_reload_start.wav": _reload_sequence(3, 0.07, 920.0, 505),
        "sfx_reload_finish.wav": _metallic_click(0.10, 1320.0, 2640.0, 606),
        "sfx_hit_impact.wav": _gunshot(0.12, 26.0, 110.0, 707),
        "sfx_ui_click.wav": _metallic_click(0.05, 1480.0, 2220.0, 808),
        "music_menu_cowboy.wav": _cowboy_intro_music(),
        "music_trail_01.wav": _scene_music_track(108.0, 146.83, (0, None, 3, 5, 7, None, 5, 3, 0, None, 7, 10, 12, None, 7, 5), (0, 0, -5, -5), 4, 2001),
        "music_trail_02.wav": _scene_music_track(100.0, 164.81, (0, 2, 3, None, 7, None, 5, 3, 2, None, 0, 3, 7, 5, 3, None), (0, -2, -5, -2), 8, 2002),
        "music_trail_03.wav": _scene_music_track(114.0, 110.00, (12, None, 10, 7, 5, None, 7, 10, 12, None, 15, 14, 12, None, 7, None), (0, 0, 3, 5), 4, 2003),
        "music_trail_04.wav": _scene_music_track(96.0, 130.81, (0, None, 1, 3, 7, None, 6, 3, 1, None, 0, None, 7, 8, 7, 3), (0, 1, 0, -2), 4, 2004),
        "music_trail_05.wav": _scene_music_track(104.0, 196.00, (0, 3, 7, None, 10, 7, 5, 3, 0, None, 5, 7, 8, 7, 3, 0), (0, -5, -4, -5), 2, 2005),
        "music_trail_06.wav": _scene_music_track(118.0, 185.00, (0, 0, 3, 6, 7, None, 6, 3, 0, 3, 7, 10, 9, 7, 3, None), (0, 0, 6, 5), 4, 2006),
        "music_snek_approach.wav": _scene_music_track(124.0, 116.54, (0, 1, None, 0, 6, 5, None, 1, 0, 1, 7, 6, 5, 1, 0, None), (0, 1, 0, 6), 4, 2007),
        "music_mine_shaft.wav": _scene_music_track(76.0, 138.59, (0, None, None, 3, 6, None, None, 1, 0, None, 7, None, 6, None, 3, None), (0, 0, -1, 0), 4, 2008, dark_drone=True),
        "music_mission_house.wav": _scene_music_track(72.0, 174.61, (0, None, 3, None, 7, 8, None, 7, 3, None, 2, None, 0, None, -1, None), (0, -4, -5, -1), 2, 2009, dark_drone=True),
        "music_snek_lair.wav": _scene_music_track(128.0, 155.56, (0, 1, 6, 7, None, 6, 1, 0, 0, 3, 6, 10, 7, 6, 1, None), (0, 1, 6, 1), 2, 2010, dark_drone=True),
        "music_level_02.wav": _scene_music_track(116.0, 164.81, (0, 3, 7, 10, 12, None, 10, 7, 3, 5, 7, None, 10, 7, 3, 0), (0, 0, 5, 7), 4, 2011),
        "music_level_03.wav": _scene_music_track(122.0, 110.00, (0, 0, 7, 7, 10, 12, 10, 7, 5, 5, 7, 10, 7, 5, 3, 0), (0, 7, 5, 3), 4, 2012),
        "music_level_04.wav": _scene_music_track(120.0, 130.81, (0, 1, 4, 5, 7, 8, 7, 5, 4, 1, 0, 4, 7, 5, 4, 1), (0, 1, 4, 1), 4, 2013),
        "music_level_05.wav": _scene_music_track(106.0, 196.00, (12, None, 11, 7, 8, None, 7, 3, 5, None, 7, 8, 7, 3, 2, 0), (0, -4, -2, -5), 2, 2014),
        "music_level_06.wav": _scene_music_track(126.0, 146.83, (0, 1, 0, 7, 8, 7, 5, 1, 0, 1, 5, 7, 10, 8, 7, 1), (0, 1, 5, 1), 4, 2015),
        "music_level_07.wav": _scene_music_track(134.0, 123.47, (0, 3, 7, 12, 11, 12, 14, 12, 7, 8, 7, 3, 5, 7, 11, 12), (0, 7, 8, 7), 2, 2016),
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

