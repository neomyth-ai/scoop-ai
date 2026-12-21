#!/usr/bin/env python3
"""
Scoop.ai Launch Film (v2 Edgy Cut) — 110.00 BPM Fast-Start Commercial Mix
-------------------------------------------------------------------------
39.273s exact (18.0 Bars @ 110.00 BPM | BEAT = 0.54545s | BAR = 2.18182s)
Zero slow intro: launches into a 1-bar snare/synth build slamming straight
into DRUM DROP #1 at 2.182s!

  - Chunk 1 ( 0.000s - 15.273s | 7 Bars | Src  15.285s ->  30.558s):
      1-Bar Fast Riser (0-2.18s) -> HUGE DRUM DROP #1 (2.18s -> 15.27s)!
  - Chunk 2 (15.273s - 24.000s | 4 Bars | Src  34.922s ->  43.649s):
      Soaring Chorus Synth Lead (YouTube Tutorials + Models & Workflows)!
  - Chunk 3 (24.000s - 32.727s | 4 Bars | Src  52.376s ->  61.103s):
      Climax Peak Groove (Custom Feeds + Hands-Free Voice + 0.0% CPU)!
  - Chunk 4 (32.727s - 39.273s | 3 Bars | Src 146.195s -> 152.740s):
      Crisp Natural Synth Outro to Silence (End Card & GitHub CTA)!

Mastered strictly to NeoMyth House Rules: -16.0 LUFS / <= -1.0 dBTP @ 48 kHz 24-bit WAV.
"""

import json
import math
import re
import subprocess
import wave
from pathlib import Path

import numpy as np

SR = 48000
BPM = 110.0
BEAT = 60.0 / BPM         # 0.545454545s
BAR = 4.0 * BEAT          # 2.181818182s
DURATION = 18.0 * BAR     # 39.272727s exact!
N_SAMPLES = int(round(SR * DURATION))

PROMO_DIR = Path(__file__).resolve().parent
USED_DIR = PROMO_DIR / "sfx_used"
RAW_WAV = PROMO_DIR / "audio_raw.wav"
MASTER_WAV = PROMO_DIR / "audio_master.wav"


def decode_stereo_48k(path: Path) -> np.ndarray:
    raw = subprocess.check_output([
        "ffmpeg", "-v", "error", "-i", str(path),
        "-f", "f32le", "-acodec", "pcm_f32le", "-ac", "2", "-ar", str(SR), "pipe:1",
    ])
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64).reshape(-1, 2)


_CACHE: dict[str, np.ndarray] = {}


def load_sfx(name: str, max_dur: float | None = None) -> np.ndarray:
    key = f"{name}|{max_dur}"
    if key in _CACHE:
        return _CACHE[key]
    data = decode_stereo_48k(USED_DIR / name)
    if len(data) > 0:
        env = np.max(np.abs(data), axis=1)
        pk = float(np.max(env))
        if pk > 1e-5:
            nz = np.flatnonzero(env >= pk * 0.04)
            if len(nz) > 0:
                start = max(0, int(nz[0]) - int(0.002 * SR))
                data = data[start:]
    if max_dur is not None:
        max_n = int(round(max_dur * SR))
        if len(data) > max_n:
            data = data[:max_n].copy()
            fn = min(int(0.03 * SR), max_n // 3)
            data[-fn:] *= np.linspace(1.0, 0.0, fn)[:, None]
    pk = float(np.max(np.abs(data))) if len(data) else 1.0
    if pk > 1e-6:
        data = data / pk
    _CACHE[key] = data
    return data


def add_stereo(bus: np.ndarray, clip: np.ndarray, t_sec: float, gain_db: float = 0.0, pan: float = 0.0):
    idx = int(round(t_sec * SR))
    if idx >= N_SAMPLES:
        return
    if clip.ndim == 1:
        clip = np.column_stack([clip, clip])
    gain = 10.0 ** (gain_db / 20.0)
    angle = (np.clip(pan, -1.0, 1.0) + 1.0) * (math.pi / 4.0)
    lg = gain * math.cos(angle) * math.sqrt(2.0)
    rg = gain * math.sin(angle) * math.sqrt(2.0)
    c0 = 0
    if idx < 0:
        c0 = -idx
        idx = 0
    avail = min(len(clip) - c0, N_SAMPLES - idx)
    if avail <= 0:
        return
    seg = clip[c0 : c0 + avail]
    bus[idx : idx + avail, 0] += seg[:, 0] * lg
    bus[idx : idx + avail, 1] += seg[:, 1] * rg


def build_music_bed() -> np.ndarray:
    src = decode_stereo_48k(USED_DIR / "M01_Uploaded_Synthwave_110bpm.mp3")
    bed = np.zeros((N_SAMPLES, 2), dtype=np.float64)
    xf_n = int(round(0.022 * SR))

    chunks = [
        (0.0,         15.285,  7.0 * BAR),  # 0.000 -> 15.273s (1-bar build -> FULL DRUM DROP #1 at 2.182s!)
        (7.0 * BAR,   34.922,  4.0 * BAR),  # 15.273 -> 24.000s (Soaring Chorus Lead)
        (11.0 * BAR,  52.376,  4.0 * BAR),  # 24.000 -> 32.727s (Climax Peak)
        (15.0 * BAR, 146.195,  3.0 * BAR),  # 32.727 -> 39.273s (Natural Synth Outro)
    ]

    for c_idx, (dst_s, src_s, dur_s) in enumerate(chunks):
        d0 = int(round(dst_s * SR))
        s0 = int(round(src_s * SR))
        n = min(int(round(dur_s * SR)), N_SAMPLES - d0, len(src) - s0)
        if n <= 0:
            continue
        seg = src[s0 : s0 + n].copy()
        if c_idx == 0:
            fi = int(round(0.04 * SR))
            seg[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
            bed[d0 : d0 + n] = seg
        else:
            ov = min(xf_n, d0, n)
            t = np.linspace(0.0, math.pi / 2.0, ov)[:, None]
            pre_seg = src[max(0, s0 - ov) : s0]
            bed[d0 - ov : d0] = bed[d0 - ov : d0] * np.cos(t) + pre_seg * np.sin(t)
            bed[d0 : d0 + n] = seg

    fo = int(round(1.45 * SR))
    curve = np.cos(np.linspace(0.0, math.pi / 2.0, fo)) ** 1.6
    bed[-fo:] *= curve[:, None]
    bed[-int(0.06 * SR):] = 0.0
    return bed


def build_sfx_bus() -> np.ndarray:
    sfx = np.zeros((N_SAMPLES, 2), dtype=np.float64)

    # 0.000s - 2.182s: Rapid 4-beat kinetic flash hits ("REPOS. MCPS. MODELS. TUTORIALS.")
    for k, pan in enumerate([-0.35, 0.35, -0.25, 0.25]):
        add_stereo(sfx, load_sfx("SFX11_Spacebar_Hit.wav", 0.16), k * BEAT, -9.5, pan)
    add_stereo(sfx, load_sfx("SFX09_PreDrop_Riser.mp3", 1.50), 0.700, -12.5, 0.0)

    # 2.182s (BAR 1 — MASSIVE DRUM DROP #1): "OUTPACE THE FEED. SCOOP.AI"
    add_stereo(sfx, load_sfx("SFX08_Sub_Drop_Impact.wav", 0.85), 2.182, -6.5, 0.0)
    add_stereo(sfx, load_sfx("SFX06_Fast_Texture_Whoosh.wav", 0.45), 2.080, -10.0, 0.0)
    add_stereo(sfx, load_sfx("SFX18_Stutter_Glitch_Cut.wav", 0.30), 4.364, -9.5, 0.0)

    # 6.545s (BAR 3): TRENDING REPOS & MCPs WITH TOP STARS!
    add_stereo(sfx, load_sfx("SFX08_Sub_Drop_Impact.wav", 0.70), 6.545, -7.5, 0.0)
    add_stereo(sfx, load_sfx("SFX19_Short_Wire_Swish.wav", 0.35), 6.450, -10.5, 0.0)
    for k in range(4):
        add_stereo(sfx, load_sfx("SFX04_Glitch_Tick.wav", 0.14), 7.636 + k * BEAT, -10.5, -0.4 + k * 0.26)
    add_stereo(sfx, load_sfx("SFX14_Crystal_Success.wav", 0.55), 10.909, -11.5, 0.0)
    add_stereo(sfx, load_sfx("SFX13_Camera_Shutter.wav", 0.30), 13.091, -10.0, 0.0)

    # 15.273s (BAR 7 — SOARING CHORUS): YOUTUBE AI FILMMAKING TUTORIALS & UPDATES!
    add_stereo(sfx, load_sfx("SFX07_Smooth_Air_Whoosh.wav", 0.48), 15.140, -9.5, 0.0)
    add_stereo(sfx, load_sfx("SFX08_Sub_Drop_Impact.wav", 0.75), 15.273, -7.5, 0.0)
    add_stereo(sfx, load_sfx("SFX01_OS_Cursor_Click.wav", 0.14), 17.455, -10.5, -0.2)
    add_stereo(sfx, load_sfx("SFX01_OS_Cursor_Click.wav", 0.14), 18.545, -10.5,  0.2)

    # 20.727s (BAR 9.5): MODELS RADAR + CREATOR WORKFLOWS!
    add_stereo(sfx, load_sfx("SFX18_Stutter_Glitch_Cut.wav", 0.28), 20.660, -9.0, 0.0)
    add_stereo(sfx, load_sfx("SFX13_Camera_Shutter.wav", 0.30), 22.364, -9.5, 0.0)

    # 24.000s (BAR 11 — CLIMAX PEAK): ADD YOUR OWN FEEDS & CUSTOMIZE IT!
    add_stereo(sfx, load_sfx("SFX08_Sub_Drop_Impact.wav", 0.75), 24.000, -7.0, 0.0)
    add_stereo(sfx, load_sfx("SFX02_Hand_Pop.wav", 0.16), 25.091, -10.5, -0.25)
    add_stereo(sfx, load_sfx("SFX02_Hand_Pop.wav", 0.16), 26.182, -10.5,  0.25)
    add_stereo(sfx, load_sfx("SFX17_Glass_Confirm.wav", 0.45), 27.273, -10.5, 0.0)

    # 28.364s (BAR 13): HANDS-FREE VOICE + 0.0% IDLE CPU + 1-CLICK OTA!
    add_stereo(sfx, load_sfx("SFX06_Fast_Texture_Whoosh.wav", 0.42), 28.250, -9.5, 0.0)
    add_stereo(sfx, load_sfx("SFX16_Musical_UI_Notify.wav", 0.50), 28.364, -10.5, 0.0)
    add_stereo(sfx, load_sfx("SFX18_Stutter_Glitch_Cut.wav", 0.26), 30.545, -9.5, 0.0)
    add_stereo(sfx, load_sfx("SFX14_Crystal_Success.wav", 0.55), 31.636, -10.5, 0.0)

    # 32.727s (BAR 15 — HIGH-IMPACT CLOSER): OUTPACE EVERYONE. SCOOP.AI!
    add_stereo(sfx, load_sfx("SFX08_Sub_Drop_Impact.wav", 0.90), 32.727, -6.5, 0.0)
    add_stereo(sfx, load_sfx("SFX15_Clean_Chime_Success.mp3", 0.80), 34.909, -11.5, 0.0)

    return sfx


def write_wav_24bit(path: Path, stereo: np.ndarray):
    clipped = np.clip(stereo, -0.9999, 0.9999)
    ints = np.round(clipped * (2**23 - 1)).astype(np.int32)
    b = np.empty((len(ints), 2, 3), dtype=np.uint8)
    b[:, :, 0] = ints & 0xFF
    b[:, :, 1] = (ints >> 8) & 0xFF
    b[:, :, 2] = (ints >> 16) & 0xFF
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(3)
        wf.setframerate(SR)
        wf.writeframes(b.tobytes())


def master_lufs(raw_path: Path, out_path: Path):
    p1 = subprocess.run(
        [
            "ffmpeg", "-y", "-i", str(raw_path),
            "-af", "loudnorm=I=-16.0:TP=-1.0:LRA=9:print_format=json",
            "-f", "null", "-",
        ],
        capture_output=True, text=True, check=True,
    )
    m = re.search(r"\{[^{}]*\"input_i\"[^{}]*\}", p1.stderr, re.S)
    stats = json.loads(m.group(0))
    af = (
        f"loudnorm=I=-16.0:TP=-1.0:LRA=9:linear=true"
        f":measured_I={stats['input_i']}"
        f":measured_TP={stats['input_tp']}"
        f":measured_LRA={stats['input_lra']}"
        f":measured_thresh={stats['input_thresh']}"
        f":offset={stats['target_offset']}"
        f":print_format=json"
    )
    p2 = subprocess.run(
        [
            "ffmpeg", "-y", "-i", str(raw_path),
            "-af", af, "-ar", str(SR), "-ac", "2", "-c:a", "pcm_s24le", str(out_path),
        ],
        capture_output=True, text=True, check=True,
    )
    m2 = re.search(r"\{[^{}]*\"output_i\"[^{}]*\}", p2.stderr, re.S)
    out_stats = json.loads(m2.group(0)) if m2 else {}
    print(f"MASTERED {out_path.name}: I={out_stats.get('output_i')} LUFS | TP={out_stats.get('output_tp')} dBTP | Dur={DURATION:.3f}s")


def main():
    music = build_music_bed()
    sfx = build_sfx_bus()
    mix = music * (10.0 ** (-2.2 / 20.0)) + sfx * (10.0 ** (-1.0 / 20.0))
    pk = float(np.max(np.abs(mix)))
    if pk > 0.92:
        mix = mix * (0.92 / pk)
    write_wav_24bit(RAW_WAV, mix)
    master_lufs(RAW_WAV, MASTER_WAV)


if __name__ == "__main__":
    main()
