"""Сборка 10 серий из готовых больших частей: python3 tools/build_episodes.py [номера серий]

Нужно заранее: out/part{1,2,3}_silent.mp4 (рендер Part1..3), out/epNN_mix.wav (tools/episodes.py audio).
Remotion рендерит только вставки серии (тизер + карточка «ЧАСТЬ N» и финальную карточку),
основные куски вырезаются из готовых частей кадр в кадр. Итог: out/chuzhoy_limonad_epNN.mp4.
"""
import json
import os
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
EPS = json.load(open(os.path.join(ROOT, "src", "episodes.json")))


def run(cmd):
    subprocess.run(cmd, check=True, cwd=ROOT)


def render(n, a, b, out):
    run(["npx", "remotion", "render", "src/index.ts", f"Episode{n}", out, "--muted", f"--frames={a}-{b}", "--log=error"])


def build(ep):
    n = ep["n"]
    tag = f"{n:02d}"
    pcs = ep["pieces"]
    mains = [p for p in pcs if p["kind"] == "clip" and p["role"] == "main"]
    intro_len = mains[0]["at"]
    end = next((p for p in pcs if p["kind"] == "end"), None)
    inputs, chains, labels = [], [], []
    if intro_len:
        f = f"build/ep{tag}_intro.mp4"
        render(n, 0, intro_len - 1, f)
        inputs += ["-i", f]
        chains.append(f"[{len(inputs) // 2 - 1}:v]setpts=PTS-STARTPTS[i]")
        labels.append("[i]")
    part_idx = {}
    for k, m in enumerate(mains):
        if m["part"] not in part_idx:
            inputs += ["-i", f"out/part{m['part']}_silent.mp4"]
            part_idx[m["part"]] = len(inputs) // 2 - 1
    for k, m in enumerate(mains):
        src = part_idx[m["part"]]
        chains.append(f"[{src}:v]trim=start_frame={m['from']}:end_frame={m['to']},setpts=PTS-STARTPTS[m{k}]")
        labels.append(f"[m{k}]")
    if end:
        f = f"build/ep{tag}_end.mp4"
        render(n, end["at"], ep["frames"] - 1, f)
        inputs += ["-i", f]
        chains.append(f"[{len(inputs) // 2 - 1}:v]setpts=PTS-STARTPTS[e]")
        labels.append("[e]")
    inputs += ["-i", f"out/ep{tag}_mix.wav"]
    audio = len(inputs) // 2 - 1
    fc = ";".join(chains) + ";" + "".join(labels) + f"concat=n={len(labels)}:v=1:a=0,fps=60,scale=in_range=full:out_range=tv,format=yuv420p[v]"
    out = f"out/chuzhoy_limonad_ep{tag}.mp4"
    run(["ffmpeg", "-y", "-loglevel", "error", *inputs, "-filter_complex", fc, "-map", "[v]", "-map", f"{audio}:a",
         "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-color_range", "tv", "-colorspace", "bt709", "-color_primaries", "bt709",
         "-color_trc", "bt709", "-c:a", "aac", "-b:a", "320k", "-ar", "48000", "-shortest", "-movflags", "+faststart", out])
    print(f"серия {n}: {out}", flush=True)


if __name__ == "__main__":
    want = {int(x) for x in sys.argv[1:]} or {e["n"] for e in EPS}
    for ep in EPS:
        if ep["n"] in want:
            build(ep)
