"""SCRIPT_TIMED.md: монтажный лист всех частей с точными таймкодами из src/timeline/partN.json."""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SCENES = {
    1: {"hook": "Хук: письмо", "steps": "Ступеньки", "bottle": "Бутылка с солнышком", "boys": "Денис и Илья", "summer": "Лето бутылок",
        "fair": "Ярмарка", "bus": "Отъезд Ильи"},
    2: {"recap": "Рекап", "brand": "Бренд «Соня»", "cracks": "Трещины", "box": "Коробка 2015", "letter": "Письмо Ильи", "lie": "Первая ложь",
        "search": "Поиски", "cafe": "Кафе «Кривое солнце»"},
    3: {"recap": "Рекап", "confront": "Разговор втроём", "threat": "Ультиматум", "secret": "Секретный ингредиент", "event": "Презентация",
        "final": "Год спустя"},
}
WHO = {"SONYA": "Соня (рассказ)", "SONYA_D": "Соня", "DEN": "Денис", "ILYA": "Илья", "ILYA_L": "Илья (письмо)", "HOST": "Ведущий"}


def tc(t):
    m, s = divmod(t, 60)
    return f"{int(m)}:{s:05.2f}"


out = ["# «ЧУЖОЙ ЛИМОНАД»: монтажный лист", "", "Сгенерировано `tools/script_timed.py` из `src/timeline/partN.json`. 1920×1080, 60 fps.", ""]
for p in (1, 2, 3):
    tl = json.load(open(os.path.join(ROOT, "src", "timeline", f"part{p}.json")))
    out += [f"# Часть {p}. {tl['title']} · {tc(tl['duration'])}", ""]
    for sc in tl["scenes"]:
        out += [f"## {SCENES[p].get(sc['id'], sc['id'])} · {tc(sc['start'])}–{tc(sc['end'])}", "", "| Таймкод | Кто | Реплика |", "|---|---|---|"]
        for ln in tl["lines"]:
            if ln["scene"] == sc["id"]:
                out.append(f"| {tc(ln['start'])}–{tc(ln['end'])} | {WHO.get(ln['speaker'], ln['speaker'])} | {ln['text']} |")
        sfx = [c for c in tl["sfx"] if c["scene"] == sc["id"]]
        mus = [m for m in tl["music"] if sc["start"] - 0.01 <= m["t"] < sc["end"]]
        if mus:
            out += ["", "Музыка: " + ", ".join(f"{tc(m['t'])} {m['mood']}" for m in mus)]
        if sfx:
            out += ["", "Звук: " + ", ".join(f"{tc(c['t'])} {c['name']}" for c in sfx)]
        out.append("")
open(os.path.join(ROOT, "SCRIPT_TIMED.md"), "w").write("\n".join(out))
print("SCRIPT_TIMED.md")
