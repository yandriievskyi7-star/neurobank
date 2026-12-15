"""Контактный лист: python3 tools/sheet.py <dir> <out_prefix> [cols] [per_sheet]"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont
d, outp = sys.argv[1], sys.argv[2]
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 4
per = int(sys.argv[4]) if len(sys.argv) > 4 else 16
labels = json.load(open(os.path.join(d, 'labels.json'))) if os.path.exists(os.path.join(d, 'labels.json')) else {}
files = sorted(x for x in os.listdir(d) if x.endswith('.png'))
font = ImageFont.load_default(size=22)
for si in range(0, len(files), per):
    chunk = files[si:si + per]
    ims = [Image.open(os.path.join(d, x)).convert('RGB') for x in chunk]
    w, h = ims[0].size
    rows = (len(ims) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * w, rows * h), 'black')
    for i, (im, name) in enumerate(zip(ims, chunk)):
        x, y = (i % cols) * w, (i // cols) * h
        sheet.paste(im, (x, y))
        fr = int(name[1:6])
        lab = f"{fr} {fr/60:.1f}s {labels.get(str(fr), '')}"
        dr = ImageDraw.Draw(sheet)
        dr.rectangle([x, y, x + 330, y + 30], fill='black')
        dr.text((x + 6, y + 3), lab, fill='yellow', font=font)
    sheet.save(f"{outp}_{si // per:02d}.jpg", quality=85)
    print(f"{outp}_{si // per:02d}.jpg")
