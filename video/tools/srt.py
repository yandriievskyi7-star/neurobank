"""Субтитры .srt для YouTube из таймлайна части: python3 tools/srt.py 1|2|3 → out/chuzhoy_limonad_chN.srt

Реплики длиннее ~80 символов режутся по словам (время берётся из пословной разметки ElevenLabs),
строки — до 42 символов, не больше двух строк в титре.
"""
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
NAMES = {"SONYA": "Соня", "SONYA_D": "Соня", "DEN": "Денис", "ILYA": "Илья", "ILYA_L": "Илья", "HOST": "Ведущий"}


def ts(t):
    t = max(0.0, t)
    h, r = divmod(int(round(t * 1000)), 3600000)
    m, r = divmod(r, 60000)
    s, ms = divmod(r, 1000)
    return f"{h:02d}:{m:02d}:{s:02d},{ms:03d}"


def wrap2(words, width=42):
    lines, cur = [], ""
    for w in words:
        if cur and len(cur) + 1 + len(w) > width:
            lines.append(cur)
            cur = w
        else:
            cur = f"{cur} {w}".strip()
    lines.append(cur)
    return lines


def chunks(line, limit=84):
    """Режем реплику на титры: по концу фразы, иначе по последней запятой/тире в пределах лимита."""
    ws = line["words"]
    out, cur = [], []
    punct = (",", ":", ";", "—", ".", "!", "?", "…")
    for i, w in enumerate(ws):
        cur.append(w)
        text = " ".join(x["w"] for x in cur)
        nxt = ws[i + 1]["w"] if i + 1 < len(ws) else ""
        if not nxt:
            break
        if w["w"].endswith((".", "!", "?", "…")) and len(text) > 22:
            out.append(cur)
            cur = []
        elif len(text) + len(nxt) + 1 > limit:
            cut = max((k for k, x in enumerate(cur[:-1]) if x["w"].endswith(punct) and k >= 2), default=len(cur) - 1)
            out.append(cur[: cut + 1])
            cur = cur[cut + 1:]
    if cur:
        out.append(cur)
    return out


def items_of(tl, a=None, b=None, shift=0.0):
    """Титры реплик таймлайна; с окном [a, b) секунд — только попавшие в окно, со сдвигом shift."""
    items = []
    for ln in tl["lines"]:
        for k, ch in enumerate(chunks(ln)):
            s = ch[0]["s"] - 0.05
            e = ch[-1]["e"] + 0.25
            if a is not None and (ch[-1]["e"] <= a + 0.05 or ch[0]["s"] >= b - 0.05):
                continue
            text = " ".join(w["w"] for w in ch)
            if ln["speaker"] != "SONYA" and k == 0:
                text = f"{NAMES.get(ln['speaker'], ln['speaker'])}: {text}"
            if a is not None:
                s, e = max(s, a), min(e, b)
            items.append([s + shift, e + shift, "\n".join(wrap2(text.split()))])
    return items


def write(items, out):
    items.sort(key=lambda x: x[0])
    for x, y in zip(items, items[1:]):
        x[1] = min(x[1], y[0] - 0.02)
    with open(out, "w", encoding="utf-8") as f:
        for i, (s, e, text) in enumerate(items, 1):
            f.write(f"{i}\n{ts(s)} --> {ts(e)}\n{text}\n\n")
    print(out, len(items), "титров")


def main(part):
    tl = json.load(open(os.path.join(ROOT, "src", "timeline", f"part{part}.json")))
    write(items_of(tl), os.path.join(ROOT, "out", f"chuzhoy_limonad_ch{part}.ru.srt"))


def episodes():
    """Субтитры коротких серий по раскладке src/episodes.json."""
    tls = {p: json.load(open(os.path.join(ROOT, "src", "timeline", f"part{p}.json"))) for p in (1, 2, 3)}
    for ep in json.load(open(os.path.join(ROOT, "src", "episodes.json"))):
        items = []
        for pc in ep["pieces"]:
            if pc["kind"] == "clip":
                a, b = pc["from"] / 60, pc["to"] / 60
                items += items_of(tls[pc["part"]], a, b, pc["at"] / 60 - a)
        write(items, os.path.join(ROOT, "out", f"chuzhoy_limonad_ep{ep['n']:02d}.ru.srt"))


if __name__ == "__main__":
    if sys.argv[1:] == ["episodes"]:
        episodes()
    else:
        for p in sys.argv[1:] or ["1", "2", "3"]:
            main(int(p))
