"""story.py + build/vo/meta.json → src/timeline/part{N}.json (абсолютные секунды)."""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import story  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
META = json.load(open(os.path.join(ROOT, "build", "vo", "meta.json")))
OUTD = os.path.join(ROOT, "src", "timeline")


def build(part):
    t = 0.0
    scenes, lines, marks, sfx, music = [], [], {}, [], []
    for sid, beats in story.PARTS[part]:
        s0 = t
        marks[f"{sid}.start"] = round(t, 3)
        for b in beats:
            if b["t"] == "P":
                t += b["sec"]
            elif b["t"] == "M":
                marks[f"{sid}.{b['name']}"] = round(t, 3)
            elif b["t"] == "S":
                sfx.append({"name": b["name"], "t": round(t + b["off"], 3), "gain": b["gain"], "scene": sid})
            elif b["t"] == "MU":
                music.append({"mood": b["mood"], "t": round(t, 3)})
            elif b["t"] == "L":
                m = META[b["id"]]
                dur = m["dur"]
                words = [{"w": w["w"], "s": round(t + min(w["s"], dur - 0.05), 3), "e": round(t + min(w["e"], dur), 3)} for w in m["words"]]
                lines.append({"id": b["id"], "scene": sid, "speaker": b["speaker"], "text": b["text"],
                              "start": round(t, 3), "end": round(t + dur, 3), "words": words})
                gap = b["gap"] if b["gap"] is not None else story.DEFAULT_GAP[b["speaker"]]
                t += dur + gap
        scenes.append({"id": sid, "start": round(s0, 3), "end": round(t, 3)})
    return {"part": part, "title": story.TITLES[part], "fps": 60, "width": 1920, "height": 1080, "duration": round(t, 3),
            "scenes": scenes, "lines": lines, "marks": marks, "sfx": sfx, "music": music}


if __name__ == "__main__":
    os.makedirs(OUTD, exist_ok=True)
    for p in story.PARTS:
        tl = build(p)
        json.dump(tl, open(os.path.join(OUTD, f"part{p}.json"), "w"), ensure_ascii=False, indent=1)
        mm, ss = divmod(tl["duration"], 60)
        print(f"Часть {p}: {int(mm)}:{ss:05.2f} ({round(tl['duration'] * 60)} кадров)")
        for s in tl["scenes"]:
            print(f"   {s['id']:9s} {s['start']:7.2f} – {s['end']:7.2f}  ({s['end'] - s['start']:.1f}s)")
