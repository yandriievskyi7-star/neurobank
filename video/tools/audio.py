"""Звук ролика: SFX, музыка и атмосфера синтезируются процедурно (numpy), сводятся с озвучкой.

Вход: src/timeline.json, build/vo/*.wav
Выход: build/mix_raw.wav (до мастеринга) и out/mix.wav (мастер: -14 LUFS, TP -1 dB)
"""
import json
import os
import subprocess

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, sosfilt

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SR = 48000
TL = json.load(open(os.path.join(ROOT, "src", "timeline.json")))
DUR = TL["duration"] + 0.6
N = int(DUR * SR)
RNG = np.random.default_rng(2011)
MK = lambda k: TL["marks"][k]  # noqa: E731
SC = {s["id"]: s for s in TL["scenes"]}


# ------------------------------------------------------------------ утилиты
def t_axis(d):
    return np.arange(int(d * SR)) / SR


def db(x):
    return 10 ** (x / 20)


def lp(x, f, order=2):
    return sosfilt(butter(order, min(f, SR / 2 - 100), "low", fs=SR, output="sos"), x)


def hp(x, f, order=2):
    return sosfilt(butter(order, f, "high", fs=SR, output="sos"), x)


def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, min(hi, SR / 2 - 100)], "band", fs=SR, output="sos"), x)


def mx(*xs):
    """Сумма сигналов разной длины (короткие дополняются нулями)."""
    n = max(len(x) for x in xs)
    out = np.zeros(n)
    for x in xs:
        out[: len(x)] += x
    return out


def env_exp(d, tau, attack=0.003):
    t = t_axis(d)
    e = np.exp(-t / tau)
    a = int(attack * SR)
    if a > 0:
        e[:a] *= np.linspace(0, 1, a)
    return e


def fade(x, fi=0.01, fo=0.05):
    x = x.copy()
    a, b = int(fi * SR), int(fo * SR)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def noise(d):
    return RNG.standard_normal(int(d * SR))


def sine(f, d, ph=0):
    return np.sin(2 * np.pi * f * t_axis(d) + ph)


def chirp(f0, f1, d, curve=1.0):
    t = t_axis(d)
    k = (t / d) ** curve
    f = f0 + (f1 - f0) * k
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def saw(f, d, detune=0.0):
    t = t_axis(d)
    ph = (f * (1 + detune) * t) % 1.0
    return 2 * ph - 1


def norm(x, peak=0.9):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * peak


def stereo(x, pan=0.0):
    l = np.cos((pan + 1) * np.pi / 4)
    r = np.sin((pan + 1) * np.pi / 4)
    return np.stack([x * l * 1.414, x * r * 1.414], axis=1)


def make_ir(d=2.4, damp=3000, pre=0.012):
    t = t_axis(d)
    irs = []
    for s in range(2):
        n = RNG.standard_normal(len(t)) * np.exp(-t * 3.2 / d * 2.2)
        n = lp(n, damp)
        n[: int(pre * SR)] = 0
        irs.append(n / np.sqrt(np.sum(n ** 2)))
    return np.stack(irs, axis=1)


IR = make_ir()
IR_SHORT = make_ir(0.8, 5000)


def reverb(x, wet=0.3, ir=None):
    ir = IR if ir is None else ir
    if x.ndim == 1:
        x = stereo(x)
    out = np.zeros((len(x) + len(ir) - 1, 2))
    for c in range(2):
        out[:, c] = fftconvolve(x[:, c], ir[:, c])
    dry = np.zeros_like(out)
    dry[: len(x)] = x
    return dry * (1 - wet) + out * wet * 2.2


def add(buf, t, sig, gain_db=0.0, pan=0.0):
    if sig.ndim == 1:
        sig = stereo(sig, pan)
    i = int(round(t * SR))
    if i < 0:
        sig = sig[-i:]
        i = 0
    j = min(len(buf), i + len(sig))
    if j > i:
        buf[i:j] += sig[: j - i] * db(gain_db)


# ------------------------------------------------------------------ SFX
def thump(f0=60, f1=40, d=0.25, tau=0.08):
    return chirp(f0, f1, d, 0.5) * env_exp(d, tau, 0.002)


def sfx_heartbeat(beats=None):
    beats = beats or [0.0, 0.27, 0.95, 1.22]
    d = max(beats) + 0.5
    x = np.zeros(int(d * SR))
    for k, b in enumerate(beats):
        s = thump(70, 38, 0.35, 0.09) + 0.3 * lp(noise(0.35), 180) * env_exp(0.35, 0.03)
        s *= 1.0 if k % 2 == 0 else 0.75
        i = int(b * SR)
        x[i:i + len(s)] += s
    return norm(lp(x, 260), 0.95)


def sfx_heartbeat_fast():
    beats, t, bpm = [], 0.0, 96
    while t < 3.3:
        beats += [t, t + 0.22]
        t += 60 / bpm
        bpm = min(160, bpm + 12)
    return sfx_heartbeat(beats)


def sfx_door_slam():
    d = 2.6
    x = np.zeros(int(d * SR))
    body = thump(85, 42, 0.7, 0.16) * 1.0
    crack = bp(noise(0.25), 300, 3500) * env_exp(0.25, 0.025)
    knock = bp(noise(0.3), 380, 520, 2) * env_exp(0.3, 0.06) * 3
    s = mx(body, crack * 0.8, knock)
    x[: len(s)] += s
    x = reverb(x, 0.35)
    return norm(x, 0.98)


def sfx_tinnitus():
    d = 3.2
    x = sine(7200, d) * 0.6 + sine(7260, d) * 0.4
    e = np.minimum(1, t_axis(d) / 0.6) * np.minimum(1, (d - t_axis(d)) / 1.4)
    return norm(x * e, 0.5)


def sfx_glitch(d=0.45):
    x = np.zeros(int(d * SR))
    t = 0.0
    while t < d - 0.03:
        seg = RNG.uniform(0.012, 0.06)
        kind = RNG.integers(0, 3)
        if kind == 0:
            s = np.sign(sine(RNG.uniform(80, 1400), seg)) * 0.6
        elif kind == 1:
            s = noise(seg) * 0.5
            s = np.round(s * 6) / 6
        else:
            s = chirp(RNG.uniform(200, 4000), RNG.uniform(100, 3000), seg)
        s = fade(s, 0.001, 0.004)
        i = int(t * SR)
        x[i:i + len(s)] += s[: len(x) - i]
        t += seg + RNG.uniform(0, 0.02)
    x = hp(x, 120)
    return norm(x, 0.8)


def sfx_riser_short(d=0.7):
    n = noise(d)
    t = t_axis(d)
    out = np.zeros_like(n)
    steps = 14
    for k in range(steps):
        a, b = int(k * len(n) / steps), int((k + 1) * len(n) / steps)
        fc = 300 * (20 ** (k / steps))
        out[a:b] = bp(n, fc * 0.7, fc * 1.4)[a:b]
    x = out * (t / d) ** 2 + 0.3 * chirp(200, 1200, d, 2) * (t / d) ** 2
    return norm(fade(x, 0.01, 0.02), 0.8)


def bell(f, d=1.2, tau=0.4):
    x = sine(f, d) + 0.4 * sine(f * 2.01, d) * env_exp(d, tau * 0.5) + 0.2 * sine(f * 3.02, d) * env_exp(d, tau * 0.3)
    return x * env_exp(d, tau, 0.002)


def sfx_sys_open(dark=False):
    d = 1.6
    x = np.zeros(int(d * SR))
    base = 220 if dark else 420
    c = chirp(base, base * 4, 0.16, 0.6) * env_exp(0.16, 0.08, 0.004)
    x[: len(c)] += c * 0.6
    sub = thump(90 if not dark else 60, 45, 0.5, 0.15)
    x[: len(sub)] += sub * 0.7
    notes = [880, 1318.5, 1760] if not dark else [440, 523.25, 622.25]
    for k, f in enumerate(notes):
        b = bell(f, 1.0, 0.35)
        i = int((0.06 + k * 0.06) * SR)
        x[i:i + len(b)] += b[: len(x) - i] * 0.35
    x = reverb(x, 0.3)
    return norm(x, 0.85)


def sfx_whoosh(d=0.55):
    n = noise(d)
    t = t_axis(d)
    out = np.zeros_like(n)
    steps = 12
    for k in range(steps):
        a, b = int(k * len(n) / steps), int((k + 1) * len(n) / steps)
        ph = k / steps
        fc = 500 + 2200 * np.sin(np.pi * ph)
        out[a:b] = bp(n, fc * 0.6, fc * 1.5)[a:b]
    e = np.sin(np.pi * (t / d)) ** 1.5
    x = out * e
    l = x * np.linspace(1.2, 0.3, len(x))
    r = x * np.linspace(0.3, 1.2, len(x))
    return np.stack([l, r], axis=1) / (np.max(np.abs(x)) + 1e-9) * 0.8


def sfx_tick_ui():
    return norm(sine(2200, 0.05) * env_exp(0.05, 0.008), 0.6)


def sfx_squeak():
    d = 0.3
    t = t_axis(d)
    f = 900 + 1100 * (t / d) + 60 * np.sin(2 * np.pi * 28 * t)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d)
    return norm(x, 0.6)


def sfx_toast():
    d = 0.9
    x = np.zeros(int(d * SR))
    for k, f in enumerate([1318.5, 1975.5]):
        b = bell(f, 0.7, 0.18)
        i = int(k * 0.07 * SR)
        x[i:i + len(b)] += b[: len(x) - i] * 0.5
    return norm(reverb(x, 0.2, IR_SHORT), 0.7)


def sfx_door_bang():
    d = 1.0
    x = np.zeros(int(d * SR))
    s = mx(thump(110, 60, 0.4, 0.1), bp(noise(0.3), 500, 2500) * env_exp(0.3, 0.03) * 0.6)
    x[: len(s)] += s
    creak = chirp(300, 520, 0.25) * 0.15 * np.sin(np.pi * t_axis(0.25) / 0.25)
    x[: len(creak)] += creak
    return norm(reverb(x, 0.2, IR_SHORT), 0.9)


def step(soft=1.0):
    return lp(noise(0.12), 900) * env_exp(0.12, 0.02) + thump(120, 70, 0.12, 0.03) * 0.5 * soft


def sfx_steps(n=3, dt=0.28):
    d = n * dt + 0.3
    x = np.zeros(int(d * SR))
    for k in range(n):
        s = step() * (1 - k * 0.2)
        i = int(k * dt * SR)
        x[i:i + len(s)] += s
    return norm(reverb(x, 0.15, IR_SHORT), 0.7)


def sfx_door_close():
    d = 0.8
    x = np.zeros(int(d * SR))
    s = mx(thump(95, 55, 0.35, 0.07), bp(noise(0.08), 1500, 4000) * env_exp(0.08, 0.01) * 0.6)
    x[: len(s)] += s
    return norm(reverb(x, 0.2, IR_SHORT), 0.8)


def sfx_alarm():
    d = 2.0
    t = t_axis(d)
    f = np.where((t * 4).astype(int) % 2 == 0, 880, 660)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR)
    x = np.tanh(3 * x) * 0.6
    x = lp(x, 3000) * (0.6 + 0.4 * np.sin(2 * np.pi * 8 * t)) * np.minimum(1, (d - t) / 0.5)
    return norm(reverb(x, 0.25), 0.7)


def sfx_typing(d=2.6):
    x = np.zeros(int(d * SR))
    t = 0.0
    while t < d - 0.05:
        c = bp(noise(0.02), 2000, 7000) * env_exp(0.02, 0.003)
        i = int(t * SR)
        x[i:i + len(c)] += c * RNG.uniform(0.5, 1.0)
        t += RNG.uniform(0.035, 0.09)
    return norm(x, 0.6)


def sfx_impact():
    d = 2.5
    x = np.zeros(int(d * SR))
    s = mx(thump(110, 36, 1.2, 0.35) * 1.2, bp(noise(0.3), 200, 6000) * env_exp(0.3, 0.04) * 0.7)
    x[: len(s)] += np.tanh(s * 1.5)
    return norm(reverb(x, 0.35), 0.98)


def sfx_tick_loop(d=3.0):
    x = np.zeros(int(d * SR))
    for k in range(int(d / 0.5)):
        c = bp(noise(0.03), 2500, 6000) * env_exp(0.03, 0.006) * (1 if k % 2 == 0 else 0.7)
        i = int(k * 0.5 * SR)
        x[i:i + len(c)] += c
    return norm(x, 0.6)


def sfx_spoon():
    d = 1.0
    x = np.zeros(int(d * SR))
    for k, tt in enumerate([0, 0.17, 0.31]):
        p = sum(sine(f, 0.5) * env_exp(0.5, 0.12 / (j + 1)) / (j + 1) for j, f in enumerate([2430, 3710, 5180, 6900]))
        i = int(tt * SR)
        x[i:i + len(p)] += p * (1 - k * 0.25)
    return norm(reverb(x, 0.2, IR_SHORT), 0.5)


def sfx_error():
    d = 0.8
    x = np.zeros(int(d * SR))
    for k in range(2):
        s = np.sign(sine(110, 0.28)) * 0.5 + np.sign(sine(165, 0.28)) * 0.4
        s = lp(s, 2500) * fade(np.ones(len(s)), 0.005, 0.03)
        i = int(k * 0.34 * SR)
        x[i:i + len(s)] += s
    return norm(x, 0.8)


def sfx_counter_roll(d=0.9):
    x = np.zeros(int(d * SR))
    n = 26
    for k in range(n):
        tt = d * (k / n) ** 1.3
        c = sine(1600 + 400 * (k % 2), 0.025) * env_exp(0.025, 0.006)
        i = int(tt * SR)
        x[i:i + len(c)] += c
    return norm(x, 0.6)


def sfx_low_hum(d=3.2):
    t = t_axis(d)
    x = sine(55, d) + 0.6 * sine(82.6, d) + 0.3 * sine(110.4, d)
    x *= np.minimum(1, t / 0.8) * np.minimum(1, (d - t) / 1.0)
    return norm(lp(x, 400), 0.8)


def sfx_chime():
    d = 2.6
    x = np.zeros(int(d * SR))
    for k, f in enumerate([1046.5, 1318.5, 1568.0, 2093.0, 2637.0]):
        b = bell(f, 1.6, 0.5)
        i = int(k * 0.07 * SR)
        x[i:i + len(b)] += b[: len(x) - i] * 0.4
    sh = hp(noise(d), 6000) * env_exp(d, 0.6) * 0.15
    x += sh
    return norm(reverb(x, 0.4), 0.85)


def sfx_scan():
    d = 0.9
    t = t_axis(d)
    x = chirp(300, 2800, d, 1.2) * (0.5 + 0.5 * np.sin(2 * np.pi * 30 * t)) * np.sin(np.pi * t / d)
    x += bp(noise(d), 3000, 9000) * 0.15 * np.sin(np.pi * t / d)
    return norm(x, 0.6)


def sfx_tag():
    d = 0.3
    x = np.zeros(int(d * SR))
    for k in range(2):
        s = sine(2200, 0.05) * env_exp(0.05, 0.015)
        i = int(k * 0.09 * SR)
        x[i:i + len(s)] += s
    return norm(x, 0.6)


def sfx_page_flip():
    d = 0.35
    t = t_axis(d)
    x = bp(noise(d), 1800, 7000) * np.sin(np.pi * t / d) ** 2
    return norm(x, 0.5)


def sfx_run_steps():
    d = 2.0
    x = np.zeros(int(d * SR))
    k = 0
    tt = 0.0
    while tt < d - 0.15:
        s = step(0.7) * (0.5 + 0.5 * tt / d)
        i = int(tt * SR)
        x[i:i + len(s)] += s
        tt += 0.17
        k += 1
    return norm(reverb(x, 0.15, IR_SHORT), 0.75)


def sfx_freeze():
    d = 2.2
    t = t_axis(d)
    x = np.zeros(int(d * SR))
    ice = sum(bell(f, 1.6, 0.5) for f in [3520, 2960, 2637, 2217])
    x[: len(ice)] += ice * 0.25
    drop = chirp(220, 40, 1.2, 0.5) * env_exp(1.2, 0.5, 0.005)
    x[: len(drop)] += drop * 0.8
    x += hp(noise(d), 5000) * 0.05 * np.exp(-t * 2)
    return norm(reverb(x, 0.45), 0.85)


def sfx_boom():
    pre = 0.6  # обратная волна перед ударом
    d = pre + 4.0
    x = np.zeros(int(d * SR))
    sw = bp(noise(pre), 300, 4000) * (t_axis(pre) / pre) ** 3
    x[: len(sw)] += sw * 0.5
    b = np.tanh(2.2 * (thump(70, 30, 2.5, 0.9) + 0.4 * lp(noise(2.5), 300) * env_exp(2.5, 0.5)))
    i = int(pre * SR)
    x[i:i + len(b)] += b
    sh = sum(bell(f, 2.0, 0.8) for f in [880, 1046.5, 1318.5]) * 0.2
    x[i:i + len(sh)] += sh
    return norm(reverb(x, 0.45), 0.98), pre


def sfx_final_hit():
    d = 5.0
    x = np.zeros(int(d * SR))
    b = np.tanh(2.0 * mx(thump(90, 32, 3.0, 1.0), bp(noise(0.5), 150, 5000) * env_exp(0.5, 0.08)))
    x[: len(b)] += b
    sh = sum(bell(f, 3.0, 1.0) for f in [440, 659.25, 880, 1318.5]) * 0.15
    x[: len(sh)] += sh
    return norm(reverb(x, 0.5), 0.98)


SFX = {
    "heartbeat": sfx_heartbeat, "heartbeat_fast": sfx_heartbeat_fast, "door_slam": sfx_door_slam, "tinnitus": sfx_tinnitus,
    "glitch": sfx_glitch, "riser_short": sfx_riser_short, "sys_open": sfx_sys_open, "sys_open_dark": lambda: sfx_sys_open(True),
    "whoosh": sfx_whoosh, "tick_ui": sfx_tick_ui, "squeak": sfx_squeak, "toast": sfx_toast, "door_bang": sfx_door_bang,
    "steps": sfx_steps, "door_close": sfx_door_close, "alarm": sfx_alarm, "typing": sfx_typing, "impact": sfx_impact,
    "tick_loop": sfx_tick_loop, "spoon": sfx_spoon, "error": sfx_error, "counter_roll": sfx_counter_roll,
    "low_hum": sfx_low_hum, "chime": sfx_chime, "scan": sfx_scan, "tag": sfx_tag, "page_flip": sfx_page_flip,
    "run_steps": sfx_run_steps, "freeze": sfx_freeze, "boom": sfx_boom, "final_hit": sfx_final_hit,
}
PAN = {"whoosh": 0.0, "door_bang": -0.5, "door_close": -0.5, "steps": -0.4, "spoon": 0.3, "toast": -0.25, "tag": 0.2}


# ------------------------------------------------------------------ музыка
NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(name):
    n, o = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTE[n] + 12 * (o + 1) - 69) / 12)


CH = {
    "Am": ["A2", "C3", "E3", "A3"], "F": ["F2", "A2", "C3", "F3"], "C": ["C3", "E3", "G3", "C4"], "G": ["G2", "B2", "D3", "G3"],
    "Em": ["E2", "G2", "B2", "E3"], "Dm": ["D3", "F3", "A3", "D4"], "Fmaj7": ["F2", "A2", "C3", "E3"], "Bb": ["A#2", "D3", "F3", "A#3"],
}


def pluck(f, d=0.9, bright=1.0):
    t = t_axis(d)
    x = sum(np.sin(2 * np.pi * f * k * t) * np.exp(-t * (3 + k * 2.2 / bright)) / k ** 1.15 for k in range(1, 9))
    x[: int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
    return x * 0.5


def piano(f, d=2.0):
    t = t_axis(d)
    x = sum(np.sin(2 * np.pi * f * k * 1.0005 ** k * t) * np.exp(-t * (1.2 + k * 0.9)) / k ** 1.4 for k in range(1, 7))
    x[: int(0.003 * SR)] *= np.linspace(0, 1, int(0.003 * SR))
    return x * 0.45


def pad(notes, d, cutoff=1400, att=1.2, rel=1.5):
    t = t_axis(d)
    x = np.zeros(len(t))
    for nm in notes:
        f = hz(nm) if isinstance(nm, str) else nm
        for dt in (-0.006, 0.0, 0.0065):
            x += saw(f, d, dt) * 0.18
    x = lp(x, cutoff, 2)
    e = np.minimum(1, t / att) * np.minimum(1, np.maximum(0, (d - t) / rel))
    return x * e


def kick():
    return np.tanh(2 * thump(140, 45, 0.4, 0.11)) * 0.9


def clap():
    x = np.zeros(int(0.3 * SR))
    for k in range(3):
        s = bp(noise(0.2), 900, 5000) * env_exp(0.2, 0.04 if k == 2 else 0.008)
        i = int(k * 0.011 * SR)
        x[i:i + len(s)] += s[: len(x) - i]
    return x * 0.5


def hat(open_=False):
    d = 0.25 if open_ else 0.06
    return hp(noise(d), 7000) * env_exp(d, 0.08 if open_ else 0.015) * 0.35


def bass(f, d, cutoff=600):
    x = saw(f, d) * 0.6 + sine(f, d) * 0.6
    return lp(x, cutoff, 2) * fade(np.ones(int(d * SR)), 0.005, 0.03)


def build_music():
    mus = np.zeros((N, 2))

    def place(t, sig, g=0.0, pan=0.0, until=None):
        if until is not None and t >= until:
            return
        add(mus, t, sig, g, pan)

    hook, split, lena, mission = SC["hook"], SC["split"], SC["lena"], SC["mission"]
    lie, truth, montage, emb, p2 = SC["lie"], SC["truth"], SC["montage"], SC["emb"], SC["player2"]

    # 1. ХУК: низкий гул до хлопка, затем после пробуждения — мерцающий арпеджио
    slam = MK("hook.slam")
    d = slam - 0.0
    drone = pad(["A1", "E2", "A2"], d + 0.05, 500, att=1.5, rel=0.05)
    place(0.0, drone, -6)
    wake = MK("hook.wake")
    arp = ["A4", "C5", "E5", "B5", "E5", "C5"]
    tt, k = wake, 0
    while tt < split["start"] + 1.0:
        place(tt, pluck(hz(arp[k % 6]), 1.0, 1.5) * (0.4 + 0.6 * min(1, (tt - wake) / 1.5)), -10, pan=0.3 * np.sin(k))
        tt += 0.2
        k += 1
    place(wake, pad(["A3", "E4", "B4"], split["start"] - wake + 1.5, 2500, att=1.0, rel=1.5), -14)

    # 2. БЫЛО: грустное пиано
    stalo = MK("split.stalo")
    bpm = 72
    beat = 60 / bpm
    mel = ["A3", "E4", "C4", "E4", "A3", "E4", "D4", "C4", "F3", "C4", "A3", "C4", "E3", "B3", "G3", "B3"]
    tt, k = split["start"] + 0.3, 0
    while tt < stalo:
        place(tt, piano(hz(mel[k % len(mel)]), 2.2), -9, pan=-0.2)
        tt += beat * 0.75
        k += 1
    place(split["start"], pad(["A2", "E3", "C4"], stalo - split["start"] + 1.0, 900, att=1.0, rel=1.0), -14)

    # 3. СТАЛО + ЛЕНА: ностальгичный лоу-фай, 90 BPM
    t0, t1 = stalo, MK("mission.alarm")
    bpm = 90
    b = 60 / bpm
    prog = ["Am", "F", "C", "G"]
    patt = [0, 2, 3, 1, 3, 2, 1, 2]
    bar = 4 * b
    nb = int(np.ceil((t1 - t0) / bar))
    for i in range(nb):
        cs = t0 + i * bar
        ch = CH[prog[i % 4]]
        place(cs, pad(ch, bar + 0.6, 1200, att=0.4, rel=0.6), -15, until=t1)
        for j, p in enumerate(patt):
            tt = cs + j * b / 2
            if tt < t1 - 0.05:
                f = hz(ch[p]) * 2
                place(tt, pluck(f, 0.9), -11, pan=0.25 * (1 if j % 2 else -1))
        for j in range(4):
            tt = cs + j * b
            if tt < t1 - 0.1 and i > 0:
                if j in (0, 2):
                    place(tt, kick() * 0.6, -12)
                place(tt + b / 2, hat(), -20, pan=0.3)
        place(cs, bass(hz(ch[0]) / 2, bar * 0.95, 300), -14, until=t1)

    # 4. ЗАДАНИЕ: тревожный пульс 120 BPM
    t0, t1 = MK("mission.alarm"), lie["start"]
    b = 0.5
    cin = MK("mission.counter_in")
    place(t0, pad(["A1", "A#2", "E3"], t1 - t0, 700, att=2.0, rel=0.4), -13)
    tt, k = t0 + 0.5, 0
    while tt < t1 - 0.25:
        cut = 300 + 900 * min(1, (tt - t0) / (t1 - t0))
        place(tt, bass(hz("A1"), b / 2 * 0.9, cut), -11)
        place(tt + b / 4, hat(), -22, pan=0.4)
        if tt >= cin and k % 2 == 0:
            place(tt, kick(), -10)
        if tt >= cin and k % 8 == 4:
            place(tt, clap(), -16)
        tt += b / 2
        k += 1

    # 5. ЛОЖЬ: лёгкий утренний мотив до момента лжи, затем низкий гул
    t0, t1 = lie["start"] + 0.3, MK("lie.lie")
    mel = ["C5", "E5", "G5", "E5", "F5", "A5", "G5", "E5", "D5", "G5", "F5", "D5"]
    tt, k = t0, 0
    while tt < t1 - 0.1:
        place(tt, pluck(hz(mel[k % len(mel)]), 0.7, 0.8), -15, pan=0.2)
        tt += 0.3
        k += 1
    place(t0, pad(CH["C"], t1 - t0 + 0.2, 1500, 0.6, 0.2), -18)
    place(t1, pad(["A1", "E2"], truth["start"] - t1 + 0.8, 400, 0.6, 0.8), -12)

    # 6. ПРАВДА: тёплый пэд и пиано
    t0, t1 = truth["start"], montage["start"]
    prog = ["Fmaj7", "Am", "Em", "G"]
    seg = 3.0
    i, tt = 0, t0
    while tt < t1:
        ch = CH[prog[i % 4]]
        dd = min(seg + 1.0, t1 - tt + 0.5)
        place(tt, pad(ch, dd, 1300, 0.8, 1.0), -14)
        for j, nm in enumerate([ch[-1], ch[1], ch[2]]):
            place(tt + j * 0.75, piano(hz(nm) * 2, 2.5), -14, pan=0.15, until=t1)
        tt += seg
        i += 1
    sk = MK("truth.skill")
    place(sk, pad(["E5", "A5", "B5"], 4.0, 6000, 0.3, 2.0), -20)
    place(MK("truth.secret"), pad(["A1", "A#1"], t1 - MK("truth.secret") + 0.5, 300, 0.8, 0.4), -10)

    # 7. МОНТАЖ: драйв 120 BPM
    t0, t1 = montage["start"], emb["start"]
    b = 0.5
    prog = ["Am", "F", "C", "G"]
    tt, k = t0, 0
    while tt < t1 - 0.02:
        bar_i = int((tt - t0) // 2.0)
        ch = CH[prog[bar_i % 4]]
        if k % 2 == 0:
            place(tt, kick(), -10)
        if k % 4 == 2:
            place(tt, clap(), -15)
        place(tt, hat(k % 4 == 3), -21, pan=0.35)
        f = hz(ch[0]) / 2 * (2 if k % 2 else 1)
        place(tt, bass(f, b / 2 * 0.9, 700), -15)
        if k % 2 == 0:
            place(tt, pluck(hz(ch[(k // 2) % 4]) * 4, 0.5, 1.2), -16, pan=-0.3)
        tt += b / 2
        k += 1
    place(t1 - 1.6, sfx_riser_short(1.6), -12)

    # 8. НАБЕРЕЖНАЯ: эмоциональный рост до хватки, затем тишина
    t0, grab = emb["start"], MK("emb.grab")
    run = MK("emb.run")
    prog = ["Am", "F", "C", "G"]
    b = 60 / 96
    tt, k = t0 + 0.2, 0
    while tt < grab - 0.05:
        ch = CH[prog[int((tt - t0) // (4 * b)) % 4]]
        cres = min(1, (tt - t0) / (grab - t0))
        place(tt, piano(hz(ch[k % 4]) * 2, 1.4), -16 + 8 * cres, pan=0.2 * np.sin(k))
        if tt >= run and k % 2 == 0:
            place(tt, kick() * 0.8, -12)
            place(tt, thump(180, 90, 0.3, 0.12), -14)
        tt += b / 2 if tt < run else b / 4
        k += 1
    sw = pad(["A2", "E3", "A3", "C4", "E4"], grab - t0, 2200, att=(grab - t0) * 0.8, rel=0.02)
    place(t0, sw, -10)
    cu = MK("emb.closeup")
    dcu = MK("emb.boom") - cu + 0.2
    place(cu, pad(["A4", "E5"], dcu, 3000, 1.5, 0.2) * (1 + 0.15 * np.sin(2 * np.pi * 6 * t_axis(dcu))), -20)

    # 9. ИГРОК №2: тёмный дрон, редкие ноты, финальный аккорд
    t0, end = p2["start"], MK("player2.end_card")
    place(t0, pad(["A1", "E2", "A#2"], end - t0 + 0.3, 600, 1.5, 0.4), -10)
    motif = ["A4", "C5", "E5", "D5", "C5", "B4", "A4"]
    tt, k = t0 + 1.5, 0
    while tt < end - 0.5:
        place(tt, piano(hz(motif[k % len(motif)]), 3.0), -12, pan=0.25 * np.cos(k))
        tt += 1.25
        k += 1
    tt = t0
    while tt < end:
        place(tt, thump(60, 35, 1.0, 0.4), -10)
        tt += 2.5
    place(end, pad(["A1", "A2", "E3", "C4", "E4"], DUR - end, 1500, 0.05, 3.5), -8)

    return reverb(mus, 0.22)[:N]


# ------------------------------------------------------------------ атмосфера
def build_amb():
    amb = np.zeros((N, 2))
    hook, split, lena, mission = SC["hook"], SC["split"], SC["lena"], SC["mission"]
    lie, truth, emb, p2 = SC["lie"], SC["truth"], SC["emb"], SC["player2"]

    def bed(t0, t1, sig_fn, g, fi=0.5, fo=0.5):
        d = t1 - t0
        if d <= 0:
            return
        x = sig_fn(d)
        x = fade(x, fi, fo) if x.ndim == 1 else x
        add(amb, t0, x, g)

    # подъезд (воспоминание)
    bed(MK("hook.door_in"), MK("hook.slam"), lambda d: lp(noise(d), 300) * 0.5 + bp(noise(d), 2000, 6000) * 0.03, -22, 0.3, 0.02)
    # ночной город (БЫЛО)
    bed(split["start"], MK("split.stalo") + 0.6, lambda d: lp(noise(d), 200) * 0.7, -22)
    tt = split["start"] + 0.2
    while tt < MK("split.stalo"):
        add(amb, tt, sfx_tick_ui() * 0.5, -18, -0.5)
        tt += 1.0

    # птицы утром (детская, кухня)
    def birds(d, density=0.5):
        x = np.zeros(int(d * SR))
        tt = RNG.uniform(0.2, 1.0)
        while tt < d - 0.5:
            n = RNG.integers(2, 5)
            base = RNG.uniform(2500, 4200)
            for j in range(n):
                cd = RNG.uniform(0.05, 0.12)
                c = chirp(base * RNG.uniform(0.9, 1.1), base * RNG.uniform(1.1, 1.5), cd) * np.sin(np.pi * t_axis(cd) / cd)
                i = int((tt + j * 0.11) * SR)
                if i + len(c) < len(x):
                    x[i:i + len(c)] += c * RNG.uniform(0.3, 0.8)
            tt += RNG.uniform(0.8, 2.5) / density
        return x * 0.5 + lp(noise(d), 250) * 0.15

    bed(MK("split.stalo"), MK("mission.alarm"), birds, -24)
    bed(lie["start"], truth["end"], lambda d: birds(d, 0.35) + sine(60, d) * 0.08, -25)
    # ветер и вода на набережной до хватки
    def wind(d):
        t = t_axis(d)
        x = lp(noise(d), 500) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.15 * t)) + bp(noise(d), 300, 1200) * 0.2 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.4 * t + 1))
        return x
    bed(emb["start"], MK("emb.grab"), wind, -18, 0.6, 0.02)
    # пустота игрока №2
    bed(p2["start"], TL["duration"], lambda d: lp(noise(d), 150) * 0.8, -24, 1.0, 2.0)
    return amb


# ------------------------------------------------------------------ сборка
def main():
    os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "out"), exist_ok=True)

    vo = np.zeros((N, 2))
    for ln in TL["lines"]:
        x, sr = sf.read(os.path.join(ROOT, "build", "vo", f"{ln['id']}.wav"), dtype="float64")
        assert sr == SR
        x = x / (np.max(np.abs(x)) + 1e-9) * 0.85
        g = {"SYS": -1.0, "LENA_ECHO": -2.0}.get(ln["speaker"], 0.0)
        add(vo, ln["start"], x, g)

    sfx = np.zeros((N, 2))
    cache = {}
    for c in TL["sfx"]:
        name = c["name"]
        if name not in cache:
            r = SFX[name]()
            cache[name] = r if isinstance(r, tuple) else (r, 0.0)
        sig, pre = cache[name]
        g = c["gain"] - 6
        # звук внутри реплики не должен съедать слоги: -5 dB
        if any(ln["start"] - 0.1 <= c["t"] <= ln["end"] - 0.2 for ln in TL["lines"]) and name not in ("squeak",):
            g -= 5
        add(sfx, c["t"] - pre, sig, g, PAN.get(name, 0.0))

    mus = build_music()
    amb = build_amb()

    # дакинг музыки и атмосферы под голос
    env = np.abs(vo).max(axis=1)
    win = int(0.03 * SR)
    env = np.convolve(env, np.ones(win) / win, mode="same")
    att, rel = 1 - np.exp(-1 / (0.03 * SR)), 1 - np.exp(-1 / (0.35 * SR))
    from scipy.signal import lfilter
    # асимметричное сглаживание (быстрая атака, медленный отпуск): максимум двух фильтров
    e_fast = lfilter([att], [1, -(1 - att)], env)
    e_slow = lfilter([rel], [1, -(1 - rel)], env)
    e = np.maximum(e_fast, e_slow)
    k = np.clip(e / 0.08, 0, 1)[:, None]
    # музыка: середина (где живёт речь) уходит на -14 dB, низ — на -6 dB
    low = np.stack([lp(mus[:, c], 220) for c in range(2)], axis=1)
    mus = low * (1 - 0.5 * k) + (mus - low) * (1 - 0.8 * k)
    sfx *= 1 - 0.5 * k
    amb *= 1 - 0.4 * k

    mix = vo * db(0) + sfx * db(-2) + mus * db(-6) + amb * db(4)
    for name, stem in (("vo", vo), ("sfx", sfx), ("music", mus), ("amb", amb)):
        sf.write(os.path.join(ROOT, "build", f"stem_{name}.wav"), (stem / max(1.0, np.max(np.abs(stem)))).astype(np.float32), SR)
    raw = os.path.join(ROOT, "build", "mix_raw.wav")
    sf.write(raw, (mix / max(1.0, np.max(np.abs(mix)) / 0.98)).astype(np.float32), SR, subtype="FLOAT")

    # мастеринг: мягкая компрессия + loudnorm (двухпроходный) → -14 LUFS, TP -1
    out = os.path.join(ROOT, "out", "mix.wav")
    pre = "acompressor=threshold=-18dB:ratio=2.5:attack=8:release=120:makeup=2"
    r = subprocess.run(["ffmpeg", "-hide_banner", "-i", raw, "-af", f"{pre},loudnorm=I=-14:TP=-1.0:LRA=11:print_format=json", "-f", "null", "-"],
                       capture_output=True, text=True)
    js = r.stderr[r.stderr.rfind("{"): r.stderr.rfind("}") + 1]
    m = json.loads(js)
    ln = (f"loudnorm=I=-14:TP=-1.0:LRA=11:measured_I={m['input_i']}:measured_TP={m['input_tp']}:"
          f"measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-af", f"{pre},{ln}", "-ar", str(SR), "-c:a", "pcm_s24le", out], check=True)
    print("measured:", m["input_i"], "LUFS ->", out)


if __name__ == "__main__":
    main()
