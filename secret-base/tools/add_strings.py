"""Добавляет строки в assets/lang: python3 tools/add_strings.py <файл>
Строка файла: русский ключ¦en¦uk¦de¦fr¦es¦pt¦it¦pl¦tr¦zh¦ja¦ko. «-ключ» удаляет строку. \\n — перевод строки.
Подстановки (%d, %s, %%) обязаны совпадать во всех языках."""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).parent.parent / "assets/lang"
LANGS = "en uk de fr es pt it pl tr zh ja ko".split()
tables = {c: json.loads((ROOT / f"{c}.json").read_text("utf8")) for c in LANGS}
marks = re.compile(r"%[0-9.]*[a-z%]")
args = lambda s: [m for m in marks.findall(s) if m != "%%"]
bad = 0
for line in pathlib.Path(sys.argv[1]).read_text("utf8").splitlines():
    if not line.strip() or line.startswith("#"):
        continue
    if line.startswith("-") and "¦" not in line:
        for t in tables.values():
            t.pop(line[1:].replace("\\n", "\n"), None)
        continue
    key, *rest = [p.strip(" ").replace("\\n", "\n") for p in line.split("¦")]
    if len(rest) != len(LANGS) or not all(rest):
        print("переводов", len(rest), "вместо", len(LANGS), ":", key)
        bad += 1
        continue
    for code, text in zip(LANGS, rest):
        if "%" in key and [args(key), key.count("%%")] != [args(text), text.count("%%")] and re.search(r"%[ds.]", key):
            print("подстановки", code, ":", key, "->", text)
            bad += 1
        if re.search("[ыэъёЫЭЪЁ]" if code == "uk" else "[А-Яа-яЁё]", text):
            print("русские буквы", code, ":", text)
            bad += 1
        tables[code][key] = text
if bad:
    sys.exit(1)
for code, t in tables.items():
    (ROOT / f"{code}.json").write_text(json.dumps(t, ensure_ascii=False, indent=1), "utf8")
print("строк:", len(tables["en"]))
