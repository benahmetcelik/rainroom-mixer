#!/usr/bin/env python3
"""Synthesizes 12 seamless placeholder ambience loops (original, no third-party audio).
The asset stage may replace them with CC0 recordings (same file names, see assets/data/layers.json).
Usage: python3 tools/gen_audio.py assets/audio"""
import math, random, struct, sys, wave

SR = 16000
SECS = 32
N = SR * SECS

def noise(seed):
    r = random.Random(seed)
    return [r.uniform(-1, 1) for _ in range(N)]

def lowpass(x, a):  # circular: run over x twice, keep second pass => seamless
    y, s = [0.0] * N, 0.0
    for i in range(2 * N):
        s += a * (x[i % N] - s)
        if i >= N:
            y[i - N] = s
    return y

def highpass(x, a):
    lp = lowpass(x, a)
    return [x[i] - lp[i] for i in range(N)]

def mix(*pairs):
    return [sum(g * s[i] for g, s in pairs) for i in range(N)]

def lfo(period_s, depth, phase=0.0):  # period divides SECS => seamless
    return [1 - depth + depth * 0.5 * (1 + math.sin(2 * math.pi * (i / SR) / period_s + phase)) for i in range(N)]

def drops(seed, per_sec, tone, amp, decay=0.004):
    r = random.Random(seed)
    out = [0.0] * N
    for _ in range(int(per_sec * SECS)):
        p = r.randrange(N)
        a = amp * r.uniform(0.3, 1)
        f = tone * r.uniform(0.7, 1.4)
        for k in range(int(SR * decay * 5)):
            out[(p + k) % N] += a * math.exp(-k / (SR * decay)) * math.sin(2 * math.pi * f * k / SR)
    return out

def bursts(period_s, f, duty, amp):
    out = [0.0] * N
    per = int(period_s * SR)
    for i in range(N):
        ph = (i % per) / per
        if ph < duty:
            out[i] = amp * math.sin(2 * math.pi * f * i / SR) * math.sin(math.pi * ph / duty)
    return out

def mul(x, m):
    return [x[i] * m[i] for i in range(N)]

def build(name):
    n = noise(hash(name) % 1000 + sum(map(ord, name)))
    if name == 'rain_light':
        return mix((0.5, highpass(lowpass(n, 0.6), 0.02)), (1, drops(1, 18, 2400, 0.25)))
    if name == 'rain_heavy':
        return mix((0.9, highpass(lowpass(n, 0.5), 0.015)), (1, drops(2, 60, 1800, 0.25)))
    if name == 'rain_tin_roof':
        return mix((0.4, highpass(lowpass(n, 0.55), 0.03)), (1, drops(3, 45, 3200, 0.5, 0.002)))
    if name == 'rain_window':
        return mix((0.25, highpass(lowpass(n, 0.4), 0.02)), (1, drops(4, 7, 1300, 0.6, 0.008)))
    if name == 'wind_soft':
        return mul(lowpass(n, 0.03), lfo(8, 0.7))
    if name == 'fan_box':
        hum = [0.25 * math.sin(2 * math.pi * 96 * i / SR) + 0.1 * math.sin(2 * math.pi * 192 * i / SR) for i in range(N)]
        return mix((1, hum), (0.5, lowpass(n, 0.12)))
    if name == 'stream_creek':
        return mix((0.6, mul(highpass(lowpass(n, 0.35), 0.05), lfo(2, 0.5))), (0.8, drops(5, 25, 900, 0.3, 0.01)))
    if name == 'crickets_night':
        return mix((1, bursts(0.5, 4300, 0.35, 0.18)), (0.6, bursts(0.8, 4700, 0.3, 0.12)), (0.04, lowpass(n, 0.2)))
    if name == 'thunder_distant':
        return mul(lowpass(n, 0.012), lfo(16, 0.95))
    if name == 'fire_hearth':
        return mix((0.25, lowpass(n, 0.05)), (1, drops(6, 14, 1100, 0.5, 0.001)))
    if name == 'train_cabin':
        pulse = [0.5 * math.exp(-((i % (SR // 2)) / SR) * 25) * math.sin(2 * math.pi * 60 * i / SR) for i in range(N)]
        return mix((1, pulse), (0.35, lowpass(n, 0.08)))
    if name == 'waves_shore':
        return mul(lowpass(n, 0.1), lfo(8, 0.85, 1.0))

NAMES = ['rain_light', 'rain_heavy', 'rain_tin_roof', 'rain_window', 'wind_soft', 'fan_box', 'stream_creek',
         'crickets_night', 'thunder_distant', 'fire_hearth', 'train_cabin', 'waves_shore']

if __name__ == '__main__':
    out = sys.argv[1]
    for nm in NAMES:
        x = build(nm)
        pk = max(abs(v) for v in x) or 1
        g = 0.6 / pk
        with wave.open(f'{out}/{nm}.wav', 'wb') as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, v * g)) * 32767)) for v in x))
        print('wrote', nm)
