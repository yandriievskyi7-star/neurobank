"""Нарезка истории на 10 коротких серий (каждая ≤ 1:10).

    python3 tools/episodes.py            → src/episodes.json (раскладка кадров для Remotion и ffmpeg)
    python3 tools/episodes.py audio      → + out/epNN_mix.wav (звук каждой серии, -14 LUFS)

Серия = тизер (самый острый момент этой серии) → карточка «ЧАСТЬ N» → основной кусок истории →
финальная карточка «ПРОДОЛЖЕНИЕ · ЧАСТЬ N+1» на стоп-кадре. Куски берутся из таймлайнов трёх больших частей,
поэтому картинка и звук совпадают с ними кадр в кадр.
"""
import json
import os
import re
import subprocess
import sys

import numpy as np
import soundfile as sf

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import SR, add, bell, pad, sfx_impact, sfx_riser_short, sfx_whoosh, thump  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
FPS = 60
CARD = 60  # кадров на карточку «ЧАСТЬ N»
END = 180  # кадров на финальную карточку
LIMIT = 70.0  # секунд, жёсткий потолок серии
TLS = {p: json.load(open(os.path.join(ROOT, "src", "timeline", f"part{p}.json"))) for p in (1, 2, 3)}


def line(p, i):
    return next(ln for ln in TLS[p]["lines"] if ln["id"] == i)


def _s(x):
    return re.sub(r"[«»\"„“.,!?…:;—–-]", "", x.lower())


def word(p, i, w, nth=0, end=False):
    ws = line(p, i)["words"]
    hits = [x for x in ws if _s(x["w"]) == _s(w)] or [x for x in ws if _s(x["w"]).startswith(_s(w))]
    x = hits[min(nth, len(hits) - 1)]
    return x["e"] if end else x["s"]


def ls(p, i, pre=0.15):
    return line(p, i)["start"] - pre


def le(p, i, post=0.3):
    return line(p, i)["end"] + post


def sc(p, sid, edge="start"):
    return next(s for s in TLS[p]["scenes"] if s["id"] == sid)[edge]


EPISODES = [
    dict(title="Кривое солнышко", teaser=None,
         main=[(1, 0.0, sc(1, "boys"))]),
    dict(title="Допустим, я", teaser=(1, ls(1, "p1d5"), le(1, "p1d5", 0.35)),
         main=[(1, sc(1, "boys"), sc(1, "summer"))]),
    dict(title="Ярмарка", teaser=(1, ls(1, "p1f2"), le(1, "p1f2", 0.4)),
         main=[(1, sc(1, "summer"), sc(1, "bus"))]),
    dict(title="Обещай, что отдашь", teaser=(1, ls(1, "p1e2"), le(1, "p1e3", 0.3)),
         main=[(1, sc(1, "bus"), le(1, "p1e5", 0.08)), (2, ls(2, "p2r2", 0.1), le(2, "p2r2", 0.15)), (2, sc(2, "brand"), sc(2, "cracks"))]),
    dict(title="Не тот вкус", teaser=(2, ls(2, "p2c3"), le(2, "p2c3", 0.3)),
         main=[(2, sc(2, "cracks"), sc(2, "letter"))]),
    dict(title="Письмо", teaser=(2, word(2, "p2l1", "Лимонад") - 0.25, word(2, "p2l1", "Каждую") - 0.1),
         main=[(2, sc(2, "letter"), sc(2, "search"))]),
    dict(title="Тот самый вкус", teaser=(2, ls(2, "p2k3"), le(2, "p2k3", 0.3)),
         main=[(2, sc(2, "search"), le(2, "p2k5", 0.08))]),
    dict(title="Ультиматум", teaser=(3, ls(3, "p3c4"), le(3, "p3c4", 0.3)),
         main=[(3, 0.0, le(3, "p3r1", 0.15)), (3, sc(3, "confront"), sc(3, "secret"))]),
    dict(title="Секретный ингредиент", teaser=(3, ls(3, "p3s2"), le(3, "p3s2", 0.3)),
         main=[(3, sc(3, "secret"), le(3, "p3e4", 0.3))]),
    dict(title="Правда", teaser=(3, word(3, "p3e6", "Илья") - 0.2, word(3, "p3e6", "варил", end=True) + 0.4),
         main=[(3, le(3, "p3e4", 0.3), TLS[3]["duration"])], last=True),
]


def fr(t):
    return int(round(t * FPS))


def layout():
    eps = []
    for n, e in enumerate(EPISODES, 1):
        pieces, at = [], 0
        if e["teaser"]:
            p, a, b = e["teaser"]
            pieces.append({"kind": "clip", "role": "teaser", "part": p, "from": fr(a), "to": fr(b), "at": at})
            at += fr(b) - fr(a)
        if n > 1:
            pieces.append({"kind": "card", "at": at, "len": CARD})
            at += CARD
        for p, a, b in e["main"]:
            # не захватываем начало следующей реплики
            nxt = [ln["start"] for ln in TLS[p]["lines"] if b - 0.35 < ln["start"] <= b + 0.01]
            if nxt:
                b = min(nxt) - 0.06
            pieces.append({"kind": "clip", "role": "main", "part": p, "from": fr(a), "to": fr(b), "at": at})
            at += fr(b) - fr(a)
        if not e.get("last"):
            lastclip = [x for x in pieces if x["kind"] == "clip"][-1]
            pieces.append({"kind": "end", "at": at, "len": END, "part": lastclip["part"], "frame": lastclip["to"] - 1})
            at += END
        assert all(x["to"] > x["from"] for x in pieces if x["kind"] == "clip"), f"серия {n}: пустой кусок"
        dur = at / FPS
        assert dur <= LIMIT, f"серия {n}: {dur:.2f} c > {LIMIT}"
        eps.append({"n": n, "title": e["title"], "frames": at, "pieces": pieces})
    return eps


# ------------------------------------------------------------------ звук
def sting_card():
    d = CARD / FPS + 0.8
    x = np.zeros((int(d * SR), 2))
    add(x, 0.0, sfx_whoosh(0.5), -6)
    add(x, 0.18, thump(90, 40, 0.6, 0.18), -4)
    for k, f in enumerate((880, 1318.5, 1760)):
        add(x, 0.2 + 0.05 * k, bell(f, 1.0, 0.4), -16, 0.3 * (k - 1))
    return x


def sting_end(last_t_audio):
    d = END / FPS
    x = np.zeros((int(d * SR), 2))
    add(x, 0.0, sfx_impact(), -3)
    add(x, 0.0, pad(["A1", "E2", "A#2"], d, 600, 0.05, 1.2), -10)
    add(x, 0.6, bell(440 * 2 ** (7 / 12), 2.0, 0.8), -18, -0.2)
    add(x, d - 1.6, sfx_riser_short(1.4) * 0.5, -18)
    return x


def build_audio(ep):
    mixes = {}
    out = np.zeros((int(ep["frames"] / FPS * SR) + SR, 2))
    spf = SR // FPS
    for pc in ep["pieces"]:
        a = pc["at"] * spf
        if pc["kind"] == "clip":
            if pc["part"] not in mixes:
                mixes[pc["part"]] = sf.read(os.path.join(ROOT, "out", f"part{pc['part']}_mix.wav"), dtype="float64")[0]
            seg = mixes[pc["part"]][pc["from"] * spf: pc["to"] * spf].copy()
            fi, fo = int(0.012 * SR), int(0.06 * SR)
            seg[:fi] *= np.linspace(0, 1, fi)[:, None]
            seg[-fo:] *= np.linspace(1, 0, fo)[:, None]
            if pc["role"] == "teaser":
                seg *= 0.9
            out[a: a + len(seg)] += seg
        elif pc["kind"] == "card":
            s = sting_card()
            out[a: a + len(s)] += s[: len(out) - a]
        elif pc["kind"] == "end":
            s = sting_end(a)
            out[a: a + len(s)] += s[: len(out) - a]
    out = out[: int(ep["frames"] / FPS * SR)]
    n = len(out)
    out[-int(0.08 * SR):] *= np.linspace(1, 0, int(0.08 * SR))[:, None]
    raw = os.path.join(ROOT, "build", f"ep{ep['n']:02d}_raw.wav")
    sf.write(raw, (out / max(1.0, np.max(np.abs(out)) / 0.98)).astype(np.float32), SR, subtype="FLOAT")
    dst = os.path.join(ROOT, "out", f"ep{ep['n']:02d}_mix.wav")
    r = subprocess.run(["ffmpeg", "-hide_banner", "-i", raw, "-af", "loudnorm=I=-14:TP=-1.0:LRA=11:print_format=json", "-f", "null", "-"],
                       capture_output=True, text=True)
    m = json.loads(r.stderr[r.stderr.rfind("{"): r.stderr.rfind("}") + 1])
    ln = (f"loudnorm=I=-14:TP=-1.0:LRA=11:measured_I={m['input_i']}:measured_TP={m['input_tp']}:"
          f"measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-af", ln, "-ar", str(SR), "-c:a", "pcm_s24le", dst], check=True)
    return n / SR


def main():
    eps = layout()
    json.dump(eps, open(os.path.join(ROOT, "src", "episodes.json"), "w"), ensure_ascii=False, indent=1)
    for e in eps:
        print(f"серия {e['n']:2d} «{e['title']}»: {e['frames'] / FPS:5.2f} c")
    if "audio" in sys.argv[1:]:
        os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
        for e in eps:
            build_audio(e)
        print("звук серий: out/epNN_mix.wav")


if __name__ == "__main__":
    main()
