"""SCRIPT_TIMED.md: точные таймкоды реплик и звуков из src/timeline.json."""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
TL = json.load(open(os.path.join(ROOT, "src", "timeline.json")))
NAMES = {"hook": "1. Хук", "split": "2. Было / стало", "lena": "3. Лена", "mission": "4. Задание",
         "lie": "5. Кухня: ложь", "truth": "6. Кухня: правда", "montage": "7. Три дня", "emb": "8. Набережная",
         "player2": "9. Второй игрок"}
WHO = {"NAR": "Я (Макс)", "TEMA": "Тёма", "LENA": "Лена", "LENA_ECHO": "Лена (память)", "LENA_ADULT": "Лена (взрослая)", "SYS": "Система"}


def tc(t):
    m, s = divmod(t, 60)
    return f"{int(m)}:{s:05.2f}"


out = ["# «ВТОРОЙ ШАНС» — Часть 1: монтажный лист", "",
       f"Сгенерировано из `src/timeline.json`. Длительность {tc(TL['duration'])} · {TL['width']}×{TL['height']} · {TL['fps']} fps.", ""]
for sc in TL["scenes"]:
    out += [f"## {NAMES.get(sc['id'], sc['id'])} · {tc(sc['start'])}–{tc(sc['end'])}", "",
            "| Таймкод | Кто | Реплика |", "|---|---|---|"]
    for ln in TL["lines"]:
        if ln["scene"] == sc["id"]:
            out.append(f"| {tc(ln['start'])}–{tc(ln['end'])} | {WHO.get(ln['speaker'], ln['speaker'])} | {ln['text']} |")
    sfx = [c for c in TL["sfx"] if c["scene"] == sc["id"]]
    if sfx:
        out += ["", "Звук: " + ", ".join(f"{tc(c['t'])} {c['name']}" for c in sfx)]
    out.append("")
open(os.path.join(ROOT, "SCRIPT_TIMED.md"), "w").write("\n".join(out))
print("ok", len(TL["lines"]), "lines")


# субтитры для загрузки на YouTube
def srt_tc(t):
    ms = int(round(t * 1000))
    h, ms = divmod(ms, 3600000)
    m, ms = divmod(ms, 60000)
    s, ms = divmod(ms, 1000)
    return f"{h:02d}:{m:02d}:{s:02d},{ms:03d}"


os.makedirs(os.path.join(ROOT, "out"), exist_ok=True)
srt = []
LINES = TL["lines"]
for i, ln in enumerate(LINES, 1):
    end = ln["end"] + 0.15
    if i < len(LINES):
        end = min(end, LINES[i]["start"] - 0.02)
    who = {"TEMA": "Тёма: ", "LENA": "Лена: ", "LENA_ECHO": "Лена: ", "LENA_ADULT": "Лена: ", "SYS": "[Система] "}.get(ln["speaker"], "")
    srt += [str(i), f"{srt_tc(ln['start'])} --> {srt_tc(end)}", who + ln["text"], ""]
open(os.path.join(ROOT, "out", "vtoroy_shans_ch1.ru.srt"), "w").write("\n".join(srt))
print("srt ok")
