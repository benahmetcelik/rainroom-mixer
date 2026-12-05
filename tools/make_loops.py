#!/usr/bin/env python3
"""Turns CC0 field recordings (Freesound previews, see assets/licenses/ASSETS.md) into seamless loops.
For each source: decode to mono 32 kHz, pick the steadiest LOOP-second window (lowest short-term
loudness variance: avoids clunks, voices, bumps), equal-power crossfade the tail into the head so the
loop point is inaudible, normalise to a common RMS and write 16-bit WAV (gapless with LoopMode.one).
Usage: tools/make_loops.py <src_dir_with_key.mp3> <out_dir>   (needs numpy + imageio-ffmpeg)"""
import subprocess, sys, wave, pathlib
import numpy as np, imageio_ffmpeg

SR, LOOP, XF = 32000, 40.0, 3.0
TARGET_RMS = {"thunder_distant": 0.10}  # default 0.12; thunder keeps its dynamics a bit lower

def decode(p):
    raw = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-i", str(p), "-ac", "1", "-ar", str(SR),
                          "-f", "s16le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.int16).astype(np.float64) / 32768.0

def main(src, out):
    out = pathlib.Path(out); out.mkdir(parents=True, exist_ok=True)
    for p in sorted(pathlib.Path(src).glob("*.mp3")):
        x = decode(p); key = p.stem
        x = x - x.mean()
        need = int((LOOP + XF) * SR)
        if len(x) < need + 2 * SR:
            raise SystemExit(f"{key}: source too short ({len(x)/SR:.1f}s)")
        hop = SR // 2; win = SR // 4
        frames = np.array([np.sqrt(np.mean(x[i:i+win]**2) + 1e-12) for i in range(0, len(x) - win, win)])
        db = 20 * np.log10(frames)
        best, bs = None, 1e9
        per = need // win
        for st in range(int(SR / win), len(db) - per - int(SR / win)):  # skip first/last second
            v = np.std(db[st:st+per]) + 0.5 * (np.max(db[st:st+per]) - np.median(db[st:st+per])) / 6
            if v < bs: bs, best = v, st
        s0 = best * win
        seg = x[s0:s0+need]
        L, X = int(LOOP * SR), int(XF * SR)
        t = np.linspace(0, np.pi / 2, X)
        y = seg[:L].copy()
        y[:X] = seg[:X] * np.sin(t) + seg[L:L+X] * np.cos(t)  # tail fades out over head fading in
        rms = np.sqrt(np.mean(y**2))
        y *= TARGET_RMS.get(key, 0.12) / rms
        # soft knee above 0.5 so peaky sources (fire pops, roof drips) reach the common loudness without clipping
        a = np.abs(y); k = a > 0.5
        y[k] = np.sign(y[k]) * (0.5 + 0.47 * np.tanh((a[k] - 0.5) / 0.47))
        with wave.open(str(out / f"{key}.wav"), "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((y * 32767).astype("<i2").tobytes())
        jump = abs(y[-1] - y[0])
        print(f"{key}: src {len(x)/SR:.0f}s, window @{s0/SR:.1f}s, steadiness {bs:.2f}, rms {np.sqrt(np.mean(y**2)):.3f}, loop-edge jump {jump:.4f}")

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
