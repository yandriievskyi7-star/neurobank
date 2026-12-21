"""Урезает Noto Sans CJK до знаков из assets/lang: python3 tools/make_fonts.py <папка с NotoSans{SC,JP,KR}*.ttf>
Запускать после правки китайского, японского или корейского перевода. Нужен fonttools."""
import json, pathlib, sys
from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).parent.parent
NAMES = {"zh": ("SC", "简体中文"), "ja": ("JP", "日本語"), "ko": ("KR", "한국어")}
for lang, (tag, native) in NAMES.items():
    table = json.loads((ROOT / f"assets/lang/{lang}.json").read_text("utf8"))
    text = "".join(table.values()) + native + "".join(map(chr, range(32, 127)))
    src = next(pathlib.Path(sys.argv[1]).rglob(f"NotoSans{tag}*.ttf"))
    font = TTFont(src)
    missing = {c for c in text if ord(c) > 0x2E80 and ord(c) not in font.getBestCmap()}
    s = subset.Subsetter(subset.Options(layout_features=["kern"], notdef_outline=True))
    s.populate(text=text)
    s.subset(font)
    out = ROOT / f"assets/fonts/NotoSans{tag}-subset.ttf"
    font.save(out)
    print(out.name, out.stat().st_size // 1024, "КБ, нет знаков:", missing or "—")
