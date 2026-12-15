"""Сведение звука одной части «Чужого лимонада».

    python3 tools/mix.py 1|2|3

Вход:  src/timeline/partN.json (реплики, метки, SFX-сигналы, настроения музыки), build/vo/*.wav (ElevenLabs).
Выход: out/partN_mix.wav — мастер -14 LUFS, true peak -1 dB; build/partN_stem_*.wav — стемы.

Музыка процедурная: у каждого настроения (mood) свой генератор, сегменты идут встык с короткими
кроссфейдами. Через все части проходит одна «лимонадная» тема (MOTIF). Шумовые эффекты тоже
синтезируются: сигналы из таймлайна + события, привязанные к анимации (броски, вспышки, перемотки).
"""
import json
import os
import re
import subprocess
import sys

import numpy as np
import soundfile as sf
from scipy.signal import lfilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import (  # noqa: E402
    IR_SHORT, SR, add, bass, bell, bp, chirp, clap, env_exp, fade, hat, hp, hz, kick, lp, mx, noise, norm, pad, piano,
    pluck, reverb, saw, sfx_chime, sfx_door_close, sfx_error, sfx_heartbeat, sfx_impact, sfx_riser_short, sfx_steps,
    sfx_typing, sfx_whoosh, sine, step, stereo, t_axis, thump,
)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
PART = int(sys.argv[1]) if len(sys.argv) > 1 else 1
TL = json.load(open(os.path.join(ROOT, "src", "timeline", f"part{PART}.json")))
DUR = round(TL["duration"] * 60) / 60
N = int(DUR * SR)
RNG = np.random.default_rng(100 + PART)


# ------------------------------------------------------------------ таймлайн (как src/tl.ts, но в секундах)
def fr(n):
    return n / 60.0


def M(k):
    return TL["marks"][k]


LINES = {ln["id"]: ln for ln in TL["lines"]}


def L(i):
    return LINES[i]["start"]


def _strip(x):
    return re.sub(r"[«»\"„“.,!?…:;—–-]", "", x.lower())


def WT(i, prefix, nth=0):
    ws = LINES[i]["words"]
    p = _strip(prefix)
    hits = [w for w in ws if _strip(w["w"]) == p] or [w for w in ws if _strip(w["w"]).startswith(p)]
    if not hits:
        raise KeyError(f"нет слова «{prefix}» в {i}")
    return hits[min(nth, len(hits) - 1)]["s"]


def scene_end(sid):
    return next(s["end"] for s in TL["scenes"] if s["id"] == sid)


# ------------------------------------------------------------------ гармония
CH = {
    "Am": ["A2", "C3", "E3", "A3"], "F": ["F2", "A2", "C3", "F3"], "C": ["C3", "E3", "G3", "C4"], "G": ["G2", "B2", "D3", "G3"],
    "Em": ["E2", "G2", "B2", "E3"], "Dm": ["D3", "F3", "A3", "D4"], "Bb": ["A#2", "D3", "F3", "A#3"], "E": ["E2", "G#2", "B2", "E3"],
    "A": ["A2", "C#3", "E3", "A3"], "Fmaj7": ["F2", "A2", "C3", "E3"], "Cmaj7": ["C3", "E3", "G3", "B3"], "Em7": ["E2", "G2", "B2", "D3"],
    "Dm7": ["D3", "F3", "A3", "C4"], "Am9": ["A2", "C3", "E3", "B3"], "Gsus": ["G2", "C3", "D3", "G3"], "Gm": ["G2", "A#2", "D3", "G3"],
}
# «лимонадная» тема: звучит, когда речь о том самом вкусе
MOTIF = ["E5", "G5", "A5", "G5", "E5", "D5", "C5", "D5"]
MOTIF_MINOR = ["E5", "G5", "A5", "G5", "E5", "D5", "C5", "B4"]


def grid(t0, t1, dt):
    t = t0
    while t < t1 - 1e-6:
        yield t
        t += dt


class Seg:
    """Музыкальный сегмент [t0, t1): свой буфер, мягкий вход и затухание в хвост."""

    def __init__(self, t0, t1, tail=1.5):
        self.t0, self.t1, self.tail = t0, t1, tail
        self.buf = np.zeros((int((t1 - t0 + tail) * SR) + 1, 2))

    @property
    def d(self):
        return self.t1 - self.t0

    def put(self, t, sig, g=0.0, pan=0.0):
        if t < self.t1:
            add(self.buf, t - self.t0, sig, g, pan)

    def render(self, out, fi=0.12, fo=0.7):
        n = len(self.buf)
        e = np.ones(n)
        a = min(n, int(fi * SR))
        e[:a] = np.linspace(0, 1, a)
        b = int(self.d * SR)
        f = max(1, int(fo * SR))
        seg = e[b:b + f]
        e[b:b + f] = np.linspace(1, 0, len(seg))
        e[b + f:] = 0
        add(out, self.t0, self.buf * e[:, None])


def strum(S, t, notes, inst=pluck, g=0.0, spread=0.018, d=1.2, octave=1, pan=0.0):
    for k, nm in enumerate(notes):
        S.put(t + k * spread, inst(hz(nm) * 2 ** octave, d), g, pan)


def brass(notes, d=0.35):
    t = t_axis(d)
    x = sum(saw(hz(nm), d, dt) for nm in notes for dt in (-0.004, 0.004))
    x = lp(x, 2600, 2) * np.minimum(1, t / 0.025) * np.exp(-t * 2.2)
    return fade(x, 0.002, 0.05) * 0.25


def music_box(nm, d=1.8):
    return bell(hz(nm) * 2, d, 0.55) * 0.8


def tremolo(x, rate=7.0, depth=0.35):
    return x * (1 - depth + depth * np.sin(2 * np.pi * rate * t_axis(len(x) / SR)))


def motif(S, t0, step, notes, inst=music_box, g=-14, pan=0.2, every=None):
    t, k = t0, 0
    while t < S.t1 - 0.2:
        S.put(t, inst(notes[k % len(notes)]), g, pan * np.sin(k))
        t += step
        k += 1
        if every and k % len(notes) == 0:
            t += every


# ------------------------------------------------------------------ настроения
def m_hook(S):
    S.put(S.t0, pad(["A1", "E2", "A2"], S.d + 0.3, 500, att=2.0, rel=0.1), -6)
    S.put(S.t0, pad(["C4", "E4", "B4"], S.d + 0.2, 1800, att=S.d * 0.8, rel=0.1), -20)
    for k, t in enumerate(grid(S.t0 + 0.6, S.t1 - 0.4, 1.6)):
        S.put(t, piano(hz(["A2", "E3", "C3", "B2"][k % 4]), 2.6), -9)
    S.put(S.t1 - 2.2, sfx_riser_short(2.2), -14)


def m_title(S):
    S.put(S.t0, pad(["A1", "A2", "E3", "C4", "E4", "B4"], S.d + 1.0, 2500, 0.02, 2.5), -9)
    for k, nm in enumerate(["E5", "A5", "B5", "C6", "E6"]):
        S.put(S.t0 + 0.06 * k, bell(hz(nm), 3.0, 1.0), -17, 0.3 * np.sin(k))
    S.put(S.t0, thump(60, 30, 2.0, 0.8), -6)
    motif(S, S.t0 + 1.6, 0.42, MOTIF_MINOR, g=-17, every=2.0)


def ballad(S, prog, bpm, patt=(0, 2, 3, 2, 1, 2, 3, 2), sub=2, g=-10, padg=-17, cut=1200, octave=1, grow=0.0, strings=False, bassg=None):
    b = 60 / bpm
    bar = 4 * b
    for i, t in enumerate(grid(S.t0, S.t1, bar)):
        ch = CH[prog[i % len(prog)]]
        cres = grow * (t - S.t0) / max(1.0, S.d)
        S.put(t, pad(ch, bar + 0.9, cut + 1500 * cres, 0.7, 0.9), padg + 6 * cres)
        if strings:
            S.put(t, tremolo(pad([n[:-1] + str(int(n[-1]) + 1) for n in ch[1:]], bar + 0.6, 2400, 0.8, 0.6), 6.5, 0.25), -20 + 8 * cres)
        if bassg is not None:
            S.put(t, bass(hz(ch[0]) / 2, bar * 0.95, 250), bassg)
        for j in range(4 * sub):
            tt = t + j * b / sub
            nm = ch[patt[j % len(patt)]]
            S.put(tt, piano(hz(nm) * 2 ** octave, 2.4), g + 5 * cres - (2 if j % 2 else 0), 0.25 * np.sin(j))


def groove(S, prog, bpm, kick_steps=(0, 8), clap_steps=(4, 12), hats=2, open_hat=None, bass_steps=(0, 6, 8, 14), arp=(0, 2, 3, 2),
           arp_every=2, arp_inst=pluck, arp_oct=1, arp_g=-13, padg=-17, kick_g=-10, clap_g=-15, hat_g=-21, bass_g=-14, swing=0.0, intro_bars=0):
    b = 60 / bpm
    st = b / 4
    bar = 4 * b
    for i, t in enumerate(grid(S.t0, S.t1, bar)):
        ch = CH[prog[i % len(prog)]]
        S.put(t, pad(ch, bar + 0.6, 1400, 0.3, 0.6), padg)
        drums = i >= intro_bars
        for k in range(16):
            tt = t + k * st + (swing * st if k % 2 else 0)
            if drums and k in kick_steps:
                S.put(tt, kick(), kick_g)
            if drums and k in clap_steps:
                S.put(tt, clap(), clap_g, 0.1)
            if drums and hats and k % hats == 0:
                S.put(tt, hat(open_hat is not None and k in open_hat), hat_g - (3 if k % 4 else 0), 0.35)
            if k in bass_steps:
                S.put(tt, bass(hz(ch[0]) / 2 * (2 if k % 8 == 6 else 1), st * 1.8, 500), bass_g)
            if arp and k % arp_every == 0:
                nm = ch[arp[(k // arp_every) % len(arp)]]
                S.put(tt, arp_inst(hz(nm) * 2 ** arp_oct, 0.6), arp_g, -0.3 if k % 4 else 0.3)


def m_summer_sad(S):
    ballad(S, ["Am", "F", "C", "G"], 70, g=-11, padg=-18)


def m_sad(S):
    ballad(S, ["Am", "F", "C", "E"], 64, patt=(0, 2, 3, 2), sub=1, g=-9, padg=-19, cut=900)
    motif(S, S.t0 + 4 * 60 / 64, 60 / 64, MOTIF_MINOR, inst=lambda nm: piano(hz(nm), 2.4), g=-15, every=4 * 60 / 64)


def m_magic(S):
    b = 60 / 92
    for i, t in enumerate(grid(S.t0, S.t1, 4 * b)):
        ch = CH[["C", "G", "Am", "F"][i % 4]]
        S.put(t, pad(ch, 4 * b + 0.8, 1600, 0.6, 0.8), -16)
        for j in range(16):
            nm = ch[(0, 1, 2, 3, 2, 1)[j % 6]]
            S.put(t + j * b / 4, bell(hz(nm) * 4, 0.8, 0.25), -21 + 3 * (j % 4 == 0), 0.4 * np.sin(j * 1.3))
        if i >= 2:
            S.put(t, kick() * 0.5, -16)
            for k in range(8):
                S.put(t + k * b / 2, hat(), -24, 0.4)
    motif(S, S.t0 + 8 * b, b / 2, MOTIF, g=-15, every=4 * b)


def m_boys(S):
    groove(S, ["C", "G", "Am", "F"], 104, kick_steps=(0, 7, 8), clap_steps=(4, 12), hats=2, bass_steps=(0, 3, 8, 11), arp=(0, 2, 1, 3),
           arp_every=2, arp_inst=lambda f, d: pluck(f, 0.25, 0.7), arp_g=-12, swing=0.12)


def m_tension_soft(S):
    b = 60 / 90
    for i, t in enumerate(grid(S.t0, S.t1, 4 * b)):
        ch = CH[["Am", "F", "Dm", "E"][i % 4]]
        S.put(t, pad(ch[:3], 4 * b + 0.6, 900, 0.8, 0.6), -15)
        for k in range(8):
            S.put(t + k * b / 2, bass(hz(ch[0]) / 2, b * 0.4, 260), -15 - (3 if k % 2 else 0))
            S.put(t + k * b / 2 + b / 4, hat(), -25, 0.4)


def m_love(S):
    S.put(S.t0, pad(["F2", "A2", "C3", "E3", "A3"], S.d + 1.2, 2200, 0.8, 1.2), -13)
    motif(S, S.t0 + 0.3, 0.38, MOTIF, inst=lambda nm: bell(hz(nm), 1.6, 0.6), g=-15, every=0.8)


def m_summer(S):
    groove(S, ["Am", "F", "C", "G"], 88, kick_steps=(0, 10), clap_steps=(4, 12), hats=2, bass_steps=(0, 10), arp=(0, 2, 3, 1, 3, 2, 1, 2),
           arp_every=2, arp_g=-12, swing=0.18, intro_bars=1)
    motif(S, S.t0 + 4 * 4 * 60 / 88, 60 / 88, MOTIF, inst=lambda nm: bell(hz(nm), 1.2, 0.35), g=-19, every=8 * 60 / 88)


def m_fair(S):
    b = 60 / 124
    for i, t in enumerate(grid(S.t0, S.t1, 4 * b)):
        prog = ["C", "F", "G", "C"]
        ch = CH[prog[i % 4]]
        for k in range(4):
            S.put(t + k * b, bass(hz(ch[0]) / 2 if k % 2 == 0 else hz(ch[2]) / 2, b * 0.5, 600), -13)
            if k % 2 == 1:
                S.put(t + k * b, brass([n[:-1] + str(int(n[-1]) + 1) for n in ch[1:]], 0.3), -13)
                S.put(t + k * b, clap(), -17)
            else:
                S.put(t + k * b, kick(), -12)
            S.put(t + k * b + b / 2, hat(), -22, 0.3)
    motif(S, S.t0 + 2 * 4 * b, b / 2, ["C5", "E5", "G5", "E5", "F5", "A5", "G5", "E5"], inst=lambda nm: pluck(hz(nm), 0.5, 1.4), g=-14, every=4 * b)


def m_cliff(S):
    hits = [c["t"] for c in TL["sfx"] if c["name"] == "hit" and c["t"] > S.t0]
    hit = hits[0] if hits else S.t1 - 3.0
    S.put(S.t0, pad(["A1", "E2", "A#2"], hit - S.t0 + 0.05, 600, 1.0, 0.05), -9)
    t, dt = S.t0 + 0.4, 0.8
    while t < hit - 0.3:
        S.put(t, thump(65, 35, 0.6, 0.25), -9)
        t += dt
        dt = max(0.28, dt * 0.9)
    S.put(hit - 2.6, sfx_riser_short(2.6), -11)
    S.put(hit, pad(["A1", "A2", "E3", "C4", "E4"], S.t1 - hit + 0.5, 1500, 0.05, 2.0), -10)
    motif(S, hit + 0.8, 0.5, MOTIF_MINOR, g=-15)


def m_recap(S):
    b = 60 / 96
    S.put(S.t0, pad(["A1", "E2", "C3"], S.d + 0.5, 700, 0.6, 0.5), -12)
    for k, t in enumerate(grid(S.t0 + 0.3, S.t1, b / 2)):
        S.put(t, bass(hz("A1"), b * 0.2, 300 + 600 * (t - S.t0) / S.d), -14)
        if k % 2:
            S.put(t, hat(), -24, 0.4)
    motif(S, S.t0 + 1.0, b / 2, MOTIF_MINOR, g=-18)


def m_city(S):
    groove(S, ["C", "G", "Am", "F"], 110, kick_steps=(0, 8, 10), clap_steps=(4, 12), hats=2, open_hat=(14,), bass_steps=(0, 3, 6, 8, 11, 14),
           arp=(0, 2, 3, 2), arp_every=2, arp_g=-13, intro_bars=1)


def m_suspicion(S):
    b = 60 / 96
    for i, t in enumerate(grid(S.t0, S.t1, 4 * b)):
        ch = CH[["Am", "Dm", "E", "Am"][i % 4]]
        S.put(t, pad(ch[:3], 4 * b + 0.5, 800, 0.6, 0.5), -16)
        S.put(t, kick() * 0.6, -15)
        for k in range(8):
            nm = ch[(0, 2, 3, 2)[k % 4]]
            S.put(t + k * b / 2, pluck(hz(nm) * 2, 0.22, 0.6), -12 - (2 if k % 2 else 0), -0.2 if k % 2 else 0.2)
            S.put(t + k * b / 2 + b / 4, hat(), -26, 0.4)


def m_mystery(S):
    S.put(S.t0, pad(["A1", "E2", "G2"], S.d + 0.8, 500, 1.5, 0.8), -11)
    motif(S, S.t0 + 0.8, 0.75, ["A4", "C5", "E5", "D5", "C5", "B4", "G#4", "B4"], g=-14, every=1.5)
    for t in grid(S.t0 + 0.5, S.t1, 1.0):
        S.put(t, bp(noise(0.03), 2500, 6000) * env_exp(0.03, 0.006), -26, -0.4)


def m_letter(S):
    ballad(S, ["F", "C", "Dm", "Bb"], 66, patt=(0, 2, 3, 2, 1, 2, 3, 2), sub=2, g=-12, padg=-17, cut=1300, grow=0.6, strings=True)
    b = 60 / 66
    motif(S, S.t0 + 16 * b, b, MOTIF, inst=lambda nm: piano(hz(nm), 2.6), g=-15, every=8 * b)


def m_search(S):
    b = 60 / 120
    for i, t in enumerate(grid(S.t0, S.t1, 4 * b)):
        ch = CH[["Am", "F", "C", "G"][i % 4]]
        cres = (t - S.t0) / max(1.0, S.d)
        S.put(t, pad(ch, 4 * b + 0.4, 900 + 1500 * cres, 0.5, 0.4), -16)
        for k in range(16):
            tt = t + k * b / 4
            if k % 2 == 0:
                S.put(tt, bass(hz(ch[0]) / 2, b * 0.22, 400 + 900 * cres), -13)
            S.put(tt, hat(), -25 - (3 if k % 2 else 0), 0.35)
            if k % 4 == 0:
                S.put(tt, kick() * 0.8, -12)
            if k % 2 == 1:
                S.put(tt, pluck(hz(ch[(1, 2, 3)[k % 3]]) * 4, 0.3, 1.2), -18, -0.3)


def m_cafe(S):
    b = 60 / 82
    for i, t in enumerate(grid(S.t0, S.t1, 4 * b)):
        ch = CH[["Fmaj7", "Em7", "Dm7", "Cmaj7"][i % 4]]
        strum(S, t, ch[1:], g=-13, octave=1)
        strum(S, t + 2.5 * b, ch[1:], g=-15, octave=1)
        for k in range(4):
            S.put(t + k * b, bass(hz(CH[["Fmaj7", "Em7", "Dm7", "Cmaj7"][i % 4]][k % 4]) / 2, b * 0.8, 350), -15)
            if k % 2:
                S.put(t + k * b, hp(noise(0.18), 4000) * env_exp(0.18, 0.06) * 0.3, -20, 0.3)


def m_tension(S):
    b = 60 / 80
    for i, t in enumerate(grid(S.t0, S.t1, 4 * b)):
        ch = CH[["Dm", "Bb", "Gm", "A"][i % 4]]
        cres = (t - S.t0) / max(1.0, S.d)
        S.put(t, pad([ch[0]] + ch[2:], 4 * b + 0.5, 700 + 600 * cres, 0.6, 0.5), -12)
        S.put(t, tremolo(pad([n[:-1] + str(int(n[-1]) + 2) for n in ch[1:3]], 4 * b, 2200, 0.5, 0.4), 8, 0.4), -22 + 5 * cres)
        for k in (0, 0.3):
            S.put(t + k, thump(70, 38, 0.4, 0.1), -9 - (3 if k else 0))
        for k in range(8):
            S.put(t + k * b / 2, bp(noise(0.03), 2500, 6000) * env_exp(0.03, 0.006), -24, 0.3)


def m_tender(S):
    ballad(S, ["C", "Am", "F", "G"], 72, patt=(0, 2, 3, 2), sub=2, g=-12, padg=-18, cut=1400)
    motif(S, S.t0 + 8 * 60 / 72, 60 / 72, MOTIF, inst=lambda nm: piano(hz(nm), 2.4), g=-16, every=8 * 60 / 72)


def m_doubt(S):
    S.put(S.t0, pad(["A2", "E3", "B3"], S.d + 0.8, 1000, 1.0, 0.8), -15)
    notes = ["B4", "E4", "C5", "A4", "G4", "E4"]
    for k, t in enumerate(grid(S.t0 + 0.4, S.t1, 1.35)):
        S.put(t, piano(hz(notes[k % len(notes)]), 2.8), -12, 0.2 * np.sin(k))


def m_event(S):
    groove(S, ["C", "G", "Am", "F"], 116, kick_steps=(0, 4, 8, 12), clap_steps=(4, 12), hats=2, open_hat=(2, 6, 10, 14), bass_steps=(0, 6, 8, 14),
           arp=(0, 2, 3, 1), arp_every=2, arp_g=-15, padg=-18, kick_g=-12, clap_g=-17, hat_g=-23, intro_bars=1)


def m_truth(S):
    ballad(S, ["F", "G", "Am", "C"], 76, patt=(0, 2, 3, 2, 1, 2, 3, 2), sub=2, g=-12, padg=-16, cut=1300, grow=1.0, strings=True, bassg=-17)
    S.put(S.t1 - 2.0, sfx_riser_short(2.0), -14)


def m_triumph(S):
    b = 60 / 120
    S.put(S.t0, hp(noise(2.5), 3000) * env_exp(2.5, 0.9), -14)
    groove(S, ["C", "G", "Am", "F"], 120, kick_steps=(0, 4, 8, 12), clap_steps=(4, 12), hats=1, open_hat=(2, 6, 10, 14), bass_steps=(0, 3, 6, 8, 11, 14),
           arp=(0, 2, 3, 2), arp_every=2, arp_g=-14, padg=-15, kick_g=-10, clap_g=-14, hat_g=-24)
    for i, t in enumerate(grid(S.t0, S.t1, 4 * b)):
        ch = CH[["C", "G", "Am", "F"][i % 4]]
        S.put(t, brass([n[:-1] + str(int(n[-1]) + 1) for n in ch[1:]], 0.5), -14)
    motif(S, S.t0 + 4 * b, b / 2, MOTIF, inst=lambda nm: bell(hz(nm), 1.0, 0.35), g=-14, every=2 * b)


def m_happy(S):
    groove(S, ["F", "C", "G", "Am"], 90, kick_steps=(0, 10), clap_steps=(4, 12), hats=2, bass_steps=(0, 10), arp=(0, 2, 3, 2, 1, 2),
           arp_every=2, arp_g=-13, padg=-17, swing=0.2)
    motif(S, S.t0 + 4 * 60 / 90, 60 / 90, MOTIF, inst=lambda nm: bell(hz(nm), 1.4, 0.45), g=-17, every=8 * 60 / 90)


def m_end(S):
    S.put(S.t0 + 0.3, pad(["C3", "G3", "D4", "E4", "A4"], S.d + 1.0, 2200, 0.4, 2.5), -12)
    motif(S, S.t0 + 0.8, 0.36, MOTIF + ["C5"], inst=music_box, g=-14)


MOODS = {
    "hook": m_hook, "title": m_title, "summer_sad": m_summer_sad, "magic": m_magic, "boys": m_boys, "tension_soft": m_tension_soft,
    "love": m_love, "summer": m_summer, "fair": m_fair, "sad": m_sad, "cliff": m_cliff, "recap": m_recap, "city": m_city,
    "suspicion": m_suspicion, "mystery": m_mystery, "letter": m_letter, "search": m_search, "cafe": m_cafe, "stop": None,
    "tension": m_tension, "tender": m_tender, "doubt": m_doubt, "event": m_event, "truth": m_truth, "triumph": m_triumph,
    "happy": m_happy, "end": m_end,
}
HARD_OUT = {"hook", "stop"}  # сегменты, которые обрываются резко (дальше удар / тишина)


def build_music():
    mus = np.zeros((N + SR * 3, 2))
    cues = TL["music"]
    for i, c in enumerate(cues):
        t0 = c["t"]
        t1 = cues[i + 1]["t"] if i + 1 < len(cues) else DUR
        if t1 - t0 < 0.05 or MOODS[c["mood"]] is None:
            continue
        nxt = cues[i + 1]["mood"] if i + 1 < len(cues) else None
        S = Seg(t0, t1)
        MOODS[c["mood"]](S)
        hard = c["mood"] in HARD_OUT or nxt == "stop"
        S.render(mus, fi=0.05 if c["mood"] in ("title", "triumph", "end") else 0.25, fo=0.06 if hard else 0.8)
    return reverb(mus, 0.2)[:N]


# ------------------------------------------------------------------ SFX
def bed_rain(d):
    x = lp(hp(noise(d), 400), 5000) * 0.35 + lp(noise(d), 300) * 0.25
    drops = np.zeros(len(x))
    for _ in range(int(d * 18)):
        i = RNG.integers(0, len(x) - 800)
        drops[i:i + 600] += bp(noise(600 / SR), 1500, 6000) * env_exp(600 / SR, 0.002) * RNG.uniform(0.2, 0.7)
    return fade(x + drops, 0.5, 0.8)


def bed_cicadas(d):
    t = t_axis(d)
    x = bp(noise(d), 4500, 7500) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 42 * t))) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.18 * t))
    return fade(x * 0.5 + lp(noise(d), 200) * 0.1, 0.8, 1.0)


def birds(d, density=0.6):
    x = np.zeros(int(d * SR))
    tt = RNG.uniform(0.2, 0.8)
    while tt < d - 0.6:
        base = RNG.uniform(2500, 4300)
        for j in range(int(RNG.integers(2, 5))):
            cd = RNG.uniform(0.05, 0.12)
            c = chirp(base * RNG.uniform(0.9, 1.1), base * RNG.uniform(1.1, 1.5), cd) * np.sin(np.pi * t_axis(cd) / cd)
            i = int((tt + j * 0.11) * SR)
            if i + len(c) < len(x):
                x[i:i + len(c)] += c * RNG.uniform(0.3, 0.8)
        tt += RNG.uniform(0.7, 2.2) / density
    return fade(x * 0.5 + lp(noise(d), 250) * 0.15, 0.8, 1.0)


def bed_city(d):
    t = t_axis(d)
    x = lp(noise(d), 350) * 0.6 + bp(noise(d), 400, 1500) * 0.12 * (0.6 + 0.4 * np.sin(2 * np.pi * 0.07 * t))
    for _ in range(int(d / 4)):
        cd = RNG.uniform(1.5, 3.0)
        car = bp(noise(cd), 200, 1200) * np.sin(np.pi * t_axis(cd) / cd) ** 2 * 0.8
        i = RNG.integers(0, max(1, len(x) - len(car)))
        x[i:i + len(car)] += car
    return fade(x, 0.8, 1.0)


def murmur(d, voices=14, lo=250, hi=1800):
    t = t_axis(d)
    x = np.zeros(len(t))
    for _ in range(voices):
        f = RNG.uniform(0.8, 2.6)
        amp = np.clip(np.sin(2 * np.pi * f * t + RNG.uniform(0, 6)) + RNG.uniform(-0.4, 0.4), 0, 1)
        c = RNG.uniform(lo, hi)
        x += bp(noise(d), c * 0.7, c * 1.4) * amp
    return x / voices ** 0.5


def bed_cafe(d):
    x = lp(noise(d), 500) * 0.3 + murmur(d, 8) * 0.25
    for _ in range(int(d / 3)):
        c = clink(RNG.uniform(0.5, 0.9))
        i = RNG.integers(0, max(1, len(x) - len(c)))
        x[i:i + len(c)] += c * RNG.uniform(0.05, 0.15)
    return fade(x, 0.6, 0.8)


def bed_crowd(d):
    return fade(murmur(d, 24, 200, 1500) * 0.8 + lp(noise(d), 300) * 0.2, 0.6, 1.0)


def clink(k=1.0):
    d = 0.9
    return sum(sine(f * k, d) * env_exp(d, tau) / (j + 1) for j, (f, tau) in enumerate([(2850, 0.25), (4120, 0.15), (5930, 0.1), (7300, 0.06)]))


def sfx_glass_clink():
    x = np.zeros(int(1.4 * SR))
    for k, tt in enumerate((0.0, 0.11)):
        c = clink(1.0 + 0.04 * k)
        i = int(tt * SR)
        x[i:i + len(c)] += c * (1 - 0.35 * k)
    return norm(reverb(x, 0.2, IR_SHORT), 0.7)


def sfx_rewind():
    d = 0.95
    t = t_axis(d)
    f = 300 + 3500 * (t / d) ** 1.6
    x = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.15 * np.sin(2 * np.pi * 31 * t))) / SR) * 0.4
    x += bp(noise(d), 800, 6000) * 0.4 * (0.5 + 0.5 * np.sin(2 * np.pi * 23 * t))
    x *= np.minimum(1, t / 0.05) * np.minimum(1, (d - t) / 0.08)
    s = np.stack([x * np.linspace(1.1, 0.5, len(x)), x * np.linspace(0.5, 1.1, len(x))], axis=1)
    return s / np.max(np.abs(s)) * 0.75


def sfx_meow():
    d = 0.7
    t = t_axis(d)
    f0 = 480 + 380 * np.sin(np.pi * np.minimum(1, t / 0.45)) - 120 * (t / d)
    ph = 2 * np.pi * np.cumsum(f0) / SR
    x = sum(np.sin(k * ph) / k ** 0.8 for k in range(1, 12))
    x = bp(x, 600, 3200) * np.sin(np.pi * t / d) ** 0.6
    return norm(reverb(x, 0.12, IR_SHORT), 0.6)


def sfx_bottle_open():
    d = 1.0
    x = np.zeros(int(d * SR))
    pop = thump(400, 180, 0.08, 0.015)
    x[: len(pop)] += pop
    hiss = hp(noise(0.8), 3000) * env_exp(0.8, 0.22)
    x[int(0.02 * SR): int(0.02 * SR) + len(hiss)] += hiss * 0.5
    fizz = np.zeros(len(x))
    for _ in range(70):
        i = RNG.integers(int(0.1 * SR), len(x) - 300)
        fizz[i:i + 240] += sine(RNG.uniform(3000, 7000), 240 / SR) * env_exp(240 / SR, 0.0015) * RNG.uniform(0.1, 0.3)
    return norm(x + fizz, 0.75)


def sfx_gulp():
    d = 1.1
    x = np.zeros(int(d * SR))
    for k, tt in enumerate((0.0, 0.45)):
        g = mx(chirp(320, 140, 0.16, 0.7) * env_exp(0.16, 0.05, 0.01), lp(noise(0.12), 600) * env_exp(0.12, 0.03) * 0.4)
        i = int(tt * SR)
        x[i:i + len(g)] += g * (1 - 0.2 * k)
    return norm(lp(x, 1500), 0.7)


def sfx_bike_bell():
    d = 1.6
    x = np.zeros(int(d * SR))
    for k, tt in enumerate((0.0, 0.16)):
        b = mx(bell(2350, 1.3, 0.45), 0.6 * bell(3170, 1.0, 0.3))
        i = int(tt * SR)
        x[i:i + len(b)] += b[: len(x) - i]
    return norm(reverb(x, 0.15, IR_SHORT), 0.6)


def tom(f, d=0.4):
    return chirp(f * 1.6, f, d, 0.3) * env_exp(d, 0.12) + bp(noise(d), 300, 2000) * env_exp(d, 0.03) * 0.4


def snare(d=0.25):
    return bp(noise(d), 1500, 7000) * env_exp(d, 0.06) * 0.7 + chirp(260, 180, d) * env_exp(d, 0.04) * 0.5


def cymbal(d=2.0):
    return hp(noise(d), 5000) * env_exp(d, 0.7, 0.002) * 0.6


def sfx_rimshot():
    x = np.zeros(int(2.4 * SR))
    for sig, tt in ((tom(170), 0.0), (tom(120), 0.2), (mx(snare(), 0.5 * thump(90, 50, 0.3, 0.08)), 0.42), (cymbal(1.8), 0.42)):
        i = int(tt * SR)
        x[i:i + len(sig)] += sig
    return norm(reverb(x, 0.15, IR_SHORT), 0.8)


def sfx_drumroll():
    d = 3.4
    x = np.zeros(int(d * SR))
    tt = 0.0
    while tt < d - 0.4:
        s = snare(0.08) * (0.3 + 0.7 * tt / d)
        i = int(tt * SR)
        x[i:i + len(s)] += s
        tt += 0.045
    return norm(reverb(x, 0.15, IR_SHORT), 0.7)


def sfx_applause(d=4.5):
    x = np.zeros(int(d * SR))
    for _ in range(int(d * 140)):
        tt = RNG.uniform(0, d - 0.05)
        env = min(1.0, tt / 0.4) * min(1.0, (d - tt) / 1.6)
        c = bp(noise(0.03), RNG.uniform(900, 1600), RNG.uniform(3500, 7000)) * env_exp(0.03, 0.006)
        i = int(tt * SR)
        x[i:i + len(c)] += c * env * RNG.uniform(0.4, 1.0)
    return norm(reverb(x, 0.3), 0.75)


def sfx_fanfare():
    x = np.zeros(int(3.2 * SR))
    seq = [(["C4", "E4", "G4"], 0.0, 0.16), (["C4", "E4", "G4"], 0.18, 0.16), (["C4", "E4", "G4"], 0.36, 0.16), (["C4", "F4", "A4"], 0.56, 0.3),
           (["D4", "G4", "B4"], 0.9, 0.3), (["E4", "G4", "C5"], 1.24, 1.6)]
    for notes, tt, dd in seq:
        s = brass(notes, dd) * 1.6
        i = int(tt * SR)
        x[i:i + len(s)] += s
    x[int(1.24 * SR): int(1.24 * SR) + int(1.8 * SR)] += cymbal(1.8) * 0.4
    return norm(reverb(x, 0.25), 0.8)


def sfx_bus():
    d = 5.5
    t = t_axis(d)
    pos = (t - 2.6) / 1.4
    gain = 1 / (1 + pos ** 2)
    doppler = 1 - 0.06 * np.tanh(pos * 2)
    ph = 2 * np.pi * np.cumsum(48 * doppler) / SR
    eng = sum(np.sin(k * ph) / k for k in range(1, 9))
    x = lp(eng, 900) * gain * 0.7 + bp(noise(d), 200, 1500) * gain * 0.3
    hiss = hp(noise(0.6), 2500) * env_exp(0.6, 0.2)
    x[int(0.3 * SR): int(0.3 * SR) + len(hiss)] += hiss * 0.3
    s = np.stack([x * (0.5 + 0.5 * np.clip(-pos, -1, 1) * 0.6 + 0.3), x * (0.5 - 0.5 * np.clip(-pos, -1, 1) * 0.6 + 0.3)], axis=1)
    return s / np.max(np.abs(s)) * 0.8


def sfx_tv_on():
    d = 1.0
    x = np.zeros(int(d * SR))
    c = thump(900, 300, 0.03, 0.004)
    x[: len(c)] += c
    st = bp(noise(0.45), 1000, 8000) * env_exp(0.45, 0.15)
    x[int(0.02 * SR): int(0.02 * SR) + len(st)] += st * 0.5
    wh = sine(9000, 0.9) * env_exp(0.9, 0.3) * 0.05
    x[: len(wh)] += wh
    return norm(x, 0.6)


def sfx_slam_table():
    d = 1.6
    x = np.zeros(int(d * SR))
    s = mx(np.tanh(2 * thump(120, 45, 0.5, 0.09)), bp(noise(0.12), 400, 3000) * env_exp(0.12, 0.02))
    x[: len(s)] += s
    for k in range(3):
        c = clink(0.7 + 0.1 * k) * 0.25
        i = int((0.03 + k * 0.05) * SR)
        x[i:i + len(c)] += c[: len(x) - i]
    return norm(reverb(x, 0.2, IR_SHORT), 0.95)


def creak(d=0.6, f0=180, f1=260):
    t = t_axis(d)
    f = f0 + (f1 - f0) * t / d
    imp = np.zeros(len(t))
    ph = np.cumsum(f) / SR
    imp[np.where(np.diff(np.floor(ph)) > 0)[0]] = 1
    return bp(imp, 300, 3000) * np.sin(np.pi * t / d)


def sfx_closet():
    x = np.zeros(int(1.4 * SR))
    c = creak(0.7)
    x[: len(c)] += c * 0.8
    r = bp(noise(0.8), 1500, 6000) * np.sin(np.pi * t_axis(0.8) / 0.8) * 0.25
    x[int(0.5 * SR): int(0.5 * SR) + len(r)] += r
    return norm(reverb(x, 0.15, IR_SHORT), 0.6)


def sfx_box_open():
    x = np.zeros(int(1.4 * SR))
    for k, tt in enumerate((0.0, 0.35)):
        f = mx(bp(noise(0.3), 400, 3500) * np.sin(np.pi * t_axis(0.3) / 0.3) ** 2, thump(150, 80, 0.15, 0.03) * 0.4)
        i = int(tt * SR)
        x[i:i + len(f)] += f * (1 - 0.2 * k)
    return norm(reverb(x, 0.12, IR_SHORT), 0.6)


def sfx_sub_drop():
    d = 2.8
    x = np.tanh(1.6 * chirp(90, 28, d, 0.4) * env_exp(d, 1.0, 0.01))
    return norm(x, 0.9)


def sfx_paper():
    d = 1.2
    t = t_axis(d)
    x = bp(noise(d), 1200, 7000) * (np.abs(np.sin(2 * np.pi * 2.5 * t)) ** 3) * np.sin(np.pi * t / d)
    return norm(x, 0.5)


def sfx_door_bell():
    x = np.zeros(int(1.8 * SR))
    for k in range(4):
        b = mx(bell(2650 * (1 + 0.03 * (k % 2)), 1.2, 0.35), 0.5 * bell(3980, 0.8, 0.2))
        i = int(k * 0.07 * SR)
        x[i:i + len(b)] += b[: len(x) - i] * (1 - 0.18 * k)
    return norm(reverb(x, 0.2, IR_SHORT), 0.55)


def sfx_glass_break():
    d = 2.2
    x = np.zeros(int(d * SR))
    s = mx(hp(noise(0.25), 1500) * env_exp(0.25, 0.05), thump(200, 90, 0.2, 0.04) * 0.5)
    x[: len(s)] += s
    for _ in range(40):
        c = sine(RNG.uniform(2500, 9000), 0.3) * env_exp(0.3, RNG.uniform(0.02, 0.08))
        i = int(RNG.uniform(0.0, 0.9) * SR)
        x[i:i + len(c)] += c * RNG.uniform(0.1, 0.4)
    return norm(reverb(x, 0.25), 0.85)


def bed_fridge(d):
    t = t_axis(d)
    x = sine(50, d) * 0.5 + sine(100, d) * 0.3 + sine(150, d) * 0.1 + lp(noise(d), 400) * 0.15
    return fade(x * (0.9 + 0.1 * np.sin(2 * np.pi * 0.3 * t)), 0.4, 0.6)


def sfx_salt():
    d = 1.6
    x = np.zeros(int(d * SR))
    for _ in range(160):
        tt = RNG.uniform(0, d - 0.01) ** 1.3 / d ** 0.3
        c = hp(noise(0.004), 5000) * env_exp(0.004, 0.0008)
        i = int(min(tt, d - 0.01) * SR)
        x[i:i + len(c)] += c * RNG.uniform(0.2, 1.0)
    return norm(x, 0.5)


def shutter():
    d = 0.25
    x = np.zeros(int(d * SR))
    for tt in (0.0, 0.06):
        c = bp(noise(0.02), 1500, 8000) * env_exp(0.02, 0.003)
        i = int(tt * SR)
        x[i:i + len(c)] += c
    return x


def sfx_camera_flash():
    d = 2.0
    x = np.zeros(int(d * SR))
    for tt in (0.0, 0.22, 0.5, 0.63, 0.95, 1.3):
        s = shutter() * RNG.uniform(0.5, 1.0)
        i = int(tt * SR)
        x[i:i + len(s)] += s
    w = chirp(2500, 7000, 0.4) * env_exp(0.4, 0.15) * 0.08
    x[: len(w)] += w
    return norm(x, 0.6)


def sfx_crowd_gasp():
    d = 1.8
    t = t_axis(d)
    x = np.zeros(len(t))
    for _ in range(18):
        f0 = RNG.uniform(140, 320)
        f = f0 * (1 + 0.25 * np.minimum(1, t / 0.35))
        ph = 2 * np.pi * np.cumsum(f) / SR
        v = sum(np.sin(k * ph) / k for k in range(1, 8))
        x += bp(v, 400, 1200) * np.minimum(1, t / RNG.uniform(0.08, 0.2)) * np.exp(-t * RNG.uniform(1.2, 2.2))
    x += hp(noise(d), 1500) * np.exp(-t * 4) * 0.6
    return norm(reverb(x, 0.3), 0.8)


def sfx_comic_sting():
    x = np.zeros(int(3.0 * SR))
    for notes, tt, dd in ((["A3", "C4", "E4"], 0.0, 0.18), (["A3", "C4", "E4"], 0.22, 0.18), (["G#3", "B3", "D#4", "F4"], 0.46, 1.6)):
        s = brass(notes, dd) * 1.8 + 0.4 * np.tanh(thump(80, 40, dd, 0.15))[: int(dd * SR)]
        i = int(tt * SR)
        x[i:i + len(s)] += s
    x[int(0.46 * SR): int(0.46 * SR) + int(1.8 * SR)] += cymbal(1.8) * 0.5
    return norm(reverb(x, 0.25), 0.85)


def sfx_pop():
    d = 0.25
    x = chirp(500, 1300, 0.08, 0.5) * env_exp(0.08, 0.02) + thump(300, 150, 0.08, 0.01) * 0.5
    return norm(np.concatenate([x, np.zeros(int((d - 0.08) * SR))]), 0.6)


def sfx_ding():
    x = mx(bell(1568, 1.4, 0.45), 0.6 * bell(2093, 1.2, 0.35))
    return norm(reverb(x, 0.2, IR_SHORT), 0.55)


def sfx_comic_hit():
    d = 0.9
    x = np.zeros(int(d * SR))
    s = mx(np.tanh(2 * thump(160, 60, 0.3, 0.06)), snare(0.2) * 0.6)
    x[: len(s)] += s
    sw = chirp(900, 300, 0.25) * env_exp(0.25, 0.08) * 0.25
    x[: len(sw)] += sw
    return norm(reverb(x, 0.15, IR_SHORT), 0.8)


def sfx_throw():
    w = sfx_whoosh(0.35)
    return w * 0.8


def sfx_snow_hit():
    d = 0.7
    x = mx(lp(noise(d), 1800) * env_exp(d, 0.06, 0.002), thump(140, 70, 0.2, 0.04) * 0.6)
    x += hp(noise(d), 3000) * env_exp(d, 0.12) * 0.2
    return norm(reverb(x, 0.1, IR_SHORT), 0.75)


def sfx_scratch():
    d = 0.6
    t = t_axis(d)
    rate = np.where(t < 0.18, 1.0, np.where(t < 0.36, -1.4, 0.8))
    f = 900 * (1 + 0.8 * np.sin(2 * np.pi * 3 * t)) * np.abs(rate)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.4 + bp(noise(d), 500, 4000) * 0.5
    x *= np.sin(np.pi * t / d) ** 0.5
    return norm(np.tanh(2 * x), 0.7)


def sfx_counter():
    d = 1.0
    x = np.zeros(int(d * SR))
    for k in range(22):
        tt = d * 0.9 * (k / 22) ** 1.4
        c = sine(1700 + 300 * (k % 2), 0.025) * env_exp(0.025, 0.006)
        i = int(tt * SR)
        x[i:i + len(c)] += c
    return norm(x, 0.5)


def sfx_dial():
    x = np.zeros(int(2.6 * SR))
    for tt in (0.0, 1.3):
        b = (sine(425, 0.8) * fade(np.ones(int(0.8 * SR)), 0.01, 0.02)) * 0.5
        i = int(tt * SR)
        x[i:i + len(b)] += b
    return norm(bp(x, 300, 3400), 0.5)


def sfx_heartbeat_slow(d=8.0):
    beats, t = [], 0.3
    while t < d - 0.6:
        beats += [t, t + 0.27]
        t += 1.05
    return sfx_heartbeat(beats)


BEDS = {"rain": bed_rain, "cicadas": bed_cicadas, "birds_morning": birds, "city": bed_city, "cafe_room": bed_cafe, "crowd": bed_crowd, "fridge": bed_fridge}
ONESHOT = {
    "heartbeat": lambda: sfx_heartbeat_slow(8.5) if PART == 1 else sfx_heartbeat(), "hit": sfx_impact, "rewind": sfx_rewind, "meow": sfx_meow, "glass_clink": sfx_glass_clink,
    "whoosh": lambda: sfx_whoosh(0.6), "sparkle": sfx_chime, "bottle_open": sfx_bottle_open, "gulp": sfx_gulp, "bike_bell": sfx_bike_bell,
    "rimshot": sfx_rimshot, "drumroll": sfx_drumroll, "applause": sfx_applause, "fanfare": sfx_fanfare, "bus": sfx_bus,
    "riser": lambda: sfx_riser_short(3.0), "tv_on": sfx_tv_on, "slam_table": sfx_slam_table, "closet": sfx_closet, "box_open": sfx_box_open,
    "sub_drop": sfx_sub_drop, "paper": sfx_paper, "steps_in": lambda: sfx_steps(4, 0.32), "typing": lambda: sfx_typing(3.2),
    "door_bell": sfx_door_bell, "glass_break": sfx_glass_break, "door_close": sfx_door_close, "salt": sfx_salt,
    "camera_flash": sfx_camera_flash, "crowd_gasp": sfx_crowd_gasp, "comic_sting": sfx_comic_sting, "pop": sfx_pop, "ding": sfx_ding,
    "comic_hit": sfx_comic_hit, "throw": sfx_throw, "snow_hit": sfx_snow_hit, "scratch": sfx_scratch, "counter": sfx_counter,
    "dial": sfx_dial, "error": sfx_error, "steps": lambda: sfx_steps(3, 0.3),
}
PAN = {"door_bell": -0.4, "door_close": -0.4, "steps_in": -0.3, "steps": 0.3, "meow": 0.35, "bike_bell": -0.3, "throw": 0.0}


def extras():
    """События анимации без сигнала в таймлайне: те же моменты, что в src/scenes/pN.tsx."""
    E = []
    if PART == 1:
        E += [("comic_hit", WT("p1h1", "врал"), -12)]
        for w in ("Лимон", "мята", "мёд"):
            E.append(("pop", WT("p1b3", w), -12))
        E += [("ding", WT("p1b3", "что-то"), -12), ("ding", M("bottle.remember"), -12)]
        tFlash = WT("p1d1", "Это")
        E += [("rewind", tFlash - fr(10), -8), ("throw", WT("p1d1", "залепил"), -10), ("throw", WT("p1d1", "снежком") - fr(14), -10),
              ("snow_hit", WT("p1d1", "снежком") + fr(8), -6), ("throw", WT("p1d1", "Хотя") + fr(20), -12),
              ("comic_hit", WT("p1d1", "мазал"), -9), ("whoosh", M("boys.ilya_intro"), -14), ("comic_hit", L("p1d5") + fr(30), -14)]
        for w in ("Клубника", "арбуз", "огурец"):
            E.append(("pop", WT("p1m1", w) + fr(10), -12))
        E += [("steps", WT("p1m6", "ушёл"), -14), ("closet", WT("p1e4", "И"), -12)]
    if PART == 2:
        E += [("counter", M("recap.jump"), -12), ("comic_hit", WT("p2c1", "так") + fr(20), -14),
              ("comic_hit", WT("p2c3", "Переделывайте"), -10), ("error", WT("p2c4", "Похожим"), -14), ("ding", WT("p2x2", "кривое"), -12),
              ("hit", WT("p2l1", "Лимонад"), -12), ("paper", M("letter.recipe"), -14), ("sparkle", WT("p2l4", "Я"), -16),
              ("comic_hit", M("lie.start") + fr(10), -12), ("dial", WT("p2s1", "старый"), -16), ("ding", M("search.found"), -10)]
    if PART == 3:
        for w, dt in (("Лимоны", 0), ("мята", 0), ("мёд", 0), ("щепотку", 20)):
            E.append(("pop", WT("p3s1", w) + fr(dt), -12))
        E += [("rewind", WT("p3s3", "Я") - fr(12), -8), ("whoosh", M("secret.salt"), -14), ("whoosh", L("p3s3"), -14),
              ("whoosh", WT("p3e3", "улыбнулся"), -14), ("scratch", WT("p3e4", "Денис"), -6), ("whoosh", WT("p3e6", "Денис"), -14),
              ("hit", WT("p3e6", "соль"), -10), ("sparkle", WT("p3e6", "соль"), -16)]
        for w in ("рецепт", "название", "директора"):
            E.append(("whoosh", WT("p3e7", w), -16))
        E.append(("pop", WT("p3e7", "название"), -12))
        tMine = WT("p3f5", "тоже")
        E += [("sparkle", L("p3f3") + fr(20), -16), ("rewind", WT("p3f5", "тот") - fr(12), -8), ("throw", tMine + fr(10), -10),
              ("snow_hit", tMine + fr(32), -6)]
    return E


def build_sfx_amb():
    sfx = np.zeros((N + SR * 6, 2))
    amb = np.zeros((N + SR * 6, 2))
    cues = [(c["name"], c["t"], c["gain"], c.get("scene")) for c in TL["sfx"]] + [(n, t, g, None) for n, t, g in extras()]
    cache = {}
    for name, t, g, sc in cues:
        if name == "comic_sting" and "final.what" in TL["marks"]:
            t = M("final.what")
        if name in BEDS:
            end = scene_end(sc) if sc else t + 4
            if name == "crowd" and PART == 3:
                end = M("event.after") + 0.6
            if name == "fridge":
                end = M("confront.ask")
            b = BEDS[name](max(1.0, end - t + 0.4))
            add(amb, t, b / (np.sqrt(np.mean(b ** 2)) + 1e-9) * 0.1, g + 2)
            continue
        if name not in cache:
            cache[name] = ONESHOT[name]()
        sig = cache[name]
        gg = g - 6
        if any(ln["start"] - 0.1 <= t <= ln["end"] - 0.2 for ln in TL["lines"]) and name not in ("hit", "comic_sting", "scratch", "glass_break"):
            gg -= 4  # не съедаем слоги
        add(sfx, t, sig, gg, PAN.get(name, 0.0))
    return sfx[:N], amb[:N]


# ------------------------------------------------------------------ сборка
def main():
    os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "out"), exist_ok=True)
    vo = np.zeros((N + SR * 2, 2))
    for ln in TL["lines"]:
        x, sr = sf.read(os.path.join(ROOT, "build", "vo", f"{ln['id']}.wav"), dtype="float64")
        assert sr == SR, (ln["id"], sr)
        if x.ndim > 1:
            x = x.mean(axis=1)
        x = hp(x, 70)
        x = x / (np.sqrt(np.mean(x[np.abs(x) > 0.02] ** 2)) + 1e-9) * 0.14  # ровная громкость реплик
        add(vo, ln["start"], x, 0.0, 0.0)
    vo = vo[:N]

    mus = build_music()
    sfx, amb = build_sfx_amb()

    # уровни относительно голоса
    def rms_active(x):
        m = np.abs(x).max(axis=1)
        a = x[m > 0.01 * (m.max() + 1e-9)]
        return np.sqrt(np.mean(a ** 2)) + 1e-9

    v_rms = rms_active(vo)
    mus *= v_rms * 10 ** (-11 / 20) / rms_active(mus)

    # дакинг музыки и атмосферы под голос (быстрая атака, медленный отпуск)
    env = np.abs(vo).max(axis=1)
    win = int(0.03 * SR)
    env = np.convolve(env, np.ones(win) / win, mode="same")
    att, rel = 1 - np.exp(-1 / (0.03 * SR)), 1 - np.exp(-1 / (0.4 * SR))
    e = np.maximum(lfilter([att], [1, -(1 - att)], env), lfilter([rel], [1, -(1 - rel)], env))
    k = np.clip(e / (0.25 * env.max()), 0, 1)[:, None]
    low = np.stack([lp(mus[:, c], 220) for c in range(2)], axis=1)
    mus = low * (1 - 0.45 * k) + (mus - low) * (1 - 0.62 * k)
    amb *= 1 - 0.35 * k
    sfx_scale = v_rms * 10 ** (-1 / 20) / 0.12
    sfx *= sfx_scale * (1 - 0.3 * k)
    amb *= sfx_scale

    mix = vo + sfx + mus + amb
    for name, stem in (("vo", vo), ("sfx", sfx), ("music", mus), ("amb", amb)):
        sf.write(os.path.join(ROOT, "build", f"part{PART}_stem_{name}.wav"), (stem / max(1.0, np.max(np.abs(stem)))).astype(np.float32), SR)
    raw = os.path.join(ROOT, "build", f"part{PART}_mix_raw.wav")
    sf.write(raw, (mix / max(1.0, np.max(np.abs(mix)) / 0.98)).astype(np.float32), SR, subtype="FLOAT")

    out = os.path.join(ROOT, "out", f"part{PART}_mix.wav")
    pre = "acompressor=threshold=-20dB:ratio=2.5:attack=8:release=140:makeup=2"
    r = subprocess.run(["ffmpeg", "-hide_banner", "-i", raw, "-af", f"{pre},loudnorm=I=-14:TP=-1.0:LRA=11:print_format=json", "-f", "null", "-"],
                       capture_output=True, text=True)
    m = json.loads(r.stderr[r.stderr.rfind("{"): r.stderr.rfind("}") + 1])
    ln = (f"loudnorm=I=-14:TP=-1.0:LRA=11:measured_I={m['input_i']}:measured_TP={m['input_tp']}:"
          f"measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-af", f"{pre},{ln}", "-ar", str(SR), "-c:a", "pcm_s24le", out], check=True)
    print(f"part {PART}: {DUR:.2f}s, measured {m['input_i']} LUFS -> {out}")


if __name__ == "__main__":
    main()
