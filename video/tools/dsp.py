"""Процедурный звук: DSP-утилиты, синтезаторы инструментов и библиотека шумовых эффектов (numpy/scipy).

Используется сборщиком tools/mix.py. Всё синтезируется на лету, без сэмплов.
"""
import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

SR = 48000
RNG = np.random.default_rng(2015)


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


