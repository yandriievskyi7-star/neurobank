"""Собирает src/timeline.json из раскадровки (story.py) и длительностей озвучки (build/vo/meta.json)."""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import story  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
AFTER_LINE = 0.2  # естественная микропауза после каждой реплики


def display_tokens(text):
    """Слова для субтитров с сохранением многоточий: «слово...» -> «слово…»."""
    t = re.sub(r"([?!])\.\.(?!\.)", r"\1", text).replace("...", "… ").replace("…", "… ")
    toks = [w for w in t.split() if w != "…"]
    out = []
    for w in toks:
        if not re.search(r"\w", w):
            if out:
                out[-1] += (" " + w) if w in ("—", "–") else w
            continue
        out.append(w)
    return out


def build():
    meta = json.load(open(os.path.join(ROOT, "build", "vo", "meta.json")))
    t = 0.0
    scenes, lines, marks, sfx = [], [], {}, []
    for scene_id, beats in story.SCENES:
        s0 = t
        for b in beats:
            if b["t"] == "line":
                m = meta[b["id"]]
                toks = display_tokens(b["text"])
                if len(toks) != len(m["words"]):
                    toks = [w["w"] for w in m["words"]]
                lines.append({
                    "id": b["id"], "scene": scene_id, "speaker": b["speaker"], "text": b["text"],
                    "start": round(t, 3), "end": round(t + m["speech"], 3),
                    "words": [{"w": tk, "s": round(t + w["s"], 3), "e": round(t + w["e"], 3)} for tk, w in zip(toks, m["words"])],
                })
                t += m["speech"] + AFTER_LINE
            elif b["t"] == "pause":
                t += b["sec"]
            elif b["t"] == "mark":
                marks[f"{scene_id}.{b['name']}"] = round(t, 3)
            elif b["t"] == "sfx":
                sfx.append({"name": b["name"], "t": round(t + b["offset"], 3), "gain": b["gain"], "scene": scene_id})
        scenes.append({"id": scene_id, "start": round(s0, 3), "end": round(t, 3)})
    out = {"fps": 60, "width": 1920, "height": 1080, "duration": round(t, 3),
           "scenes": scenes, "lines": lines, "marks": marks, "sfx": sfx}
    path = os.path.join(ROOT, "src", "timeline.json")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    json.dump(out, open(path, "w"), ensure_ascii=False, indent=1)
    return out


def fmt(sec):
    return f"{int(sec // 60)}:{sec % 60:05.2f}"


if __name__ == "__main__":
    tl = build()
    for s in tl["scenes"]:
        print(f"{s['id']:9s} {fmt(s['start'])} – {fmt(s['end'])}  ({s['end'] - s['start']:.1f}s)")
    print("ИТОГО:", fmt(tl["duration"]), f"= {round(tl['duration'] * 60)} кадров")
