"""Картинки для Steam. Запуск: python3 tools/make_steam_art.py bg|compose <папка кадров> [папка результата]

1) bg       — фоны неба для tests/art.gd (bg_<кадр>.png);
2) tests/art.gd снимает art_<кадр>.png;
3) compose  — ставит логотип и сохраняет файлы точных размеров.
"""
import pathlib, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = pathlib.Path(__file__).parent
BONE, AMBER = (240, 236, 226), (255, 170, 46)
# кадр: (ширина, высота, доля высоты, где земля встречает небо)
SIZES = {"header": (920, 430, .615), "main": (1232, 706, .655), "small": (924, 348, 0), "tall": (748, 896, .65),
         "library": (600, 900, .64), "hero": (3840, 1240, .60), "page": (1438, 810, .60)}


def font(size, black=True):
    return ImageFont.truetype(str(HERE / "fonts" / f"BigShouldersStencil-{'Black' if black else 'Bold'}.ttf"), int(size))


def background(w, h, line):
    rng = np.random.default_rng(7)
    y = np.linspace(0, 1, h)[:, None]
    k = np.clip(y / max(line, 1e-3), 0, 1)
    stops = [(0, (7, 13, 27)), (.45, (17, 38, 58)), (.75, (74, 62, 70)), (1, (196, 104, 52))]
    sky = np.stack([np.interp(k[:, 0], [s[0] for s in stops], [s[1][c] for s in stops]) for c in range(3)], 1)
    a = np.repeat(sky[:, None], w, 1)
    for _ in range(int(w * h / 4200)):
        sx, sy = rng.integers(w), int(rng.random() ** 1.5 * h * line * .6)
        a[sy, sx] += rng.uniform(25, 120)
    x = np.arange(w) / h
    for n, (rise, col) in enumerate([(.20, (72, 58, 66)), (.12, (38, 38, 50))]):
        ridge = sum(np.abs(np.sin(x * f * 2.2 + p + n * 2)) / f for f, p in ((1.7, .4), (3.9, 1.3), (8.3, 2.2), (17, .7)))
        top = (line - rise * .55 - rise * (ridge - ridge.mean())) * h
        a[np.arange(h)[:, None] > top[None]] = col
    a[np.arange(h) > line * h] = (25, 28, 33)
    for i in range(9):
        cy = (line + .05 + i * .06 + .012 * np.sin(x * 3 + i)) * h
        for d in range(max(1, h // 500)):
            yy = np.clip(cy.astype(int) + d, 0, h - 1)
            a[yy, np.arange(w)] = np.where((cy < h - 2)[:, None], (32, 36, 42), a[yy, np.arange(w)])
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))


def logo(width, sub=True, ss=3):
    """Логотип: OBJECT-30 трафаретом, черта с шахтой вниз и вторая строка."""
    W = width * ss
    f = font(100)
    f = font(100 * W / f.getlength("OBJECT-30"))
    x0, y0, x1, y1 = f.getbbox("OBJECT-30")
    im = Image.new("RGBA", (W, int((y1 - y0) * (1.42 if sub else 1.0)) + 2 * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.text((-x0, -y0), "OBJECT-", font=f, fill=BONE)
    d.text((-x0 + f.getlength("OBJECT-"), -y0), "30", font=f, fill=AMBER)
    if sub:
        cap = y1 - y0
        g, t = font(cap * .335, False), "UNDER THE MOUNTAIN"
        gx0, gy0, _, gy1 = g.getbbox(t)
        track = (W - sum(g.getlength(c) for c in t)) / (len(t) - 1)
        x = -gx0
        for c in t:
            d.text((x, cap * 1.14 - gy0), c, font=g, fill=BONE)
            x += g.getlength(c) + track
    return im.resize((width, round(im.height / ss)), Image.LANCZOS)


def place(im, lg, x, y, shadow=1.0):
    im = im.convert("RGBA")
    pad = lg.width // 6
    a = Image.new("L", (lg.width + 2 * pad, lg.height + 2 * pad), 0)
    a.paste(lg.getchannel("A"), (pad, pad))
    soft = np.asarray(a.filter(ImageFilter.GaussianBlur(lg.width / 28)), float) * 1.5 + np.asarray(a.filter(ImageFilter.GaussianBlur(lg.width / 160 + .6)), float) * .9
    sh = Image.new("RGBA", a.size, (4, 7, 12, 0))
    sh.putalpha(Image.fromarray(np.clip(soft * shadow, 0, 235).astype("uint8")))
    im.alpha_composite(sh, (max(0, x - pad), max(0, y - pad)), (max(0, pad - x), max(0, pad - y)))
    im.alpha_composite(lg, (x, y))
    return im.convert("RGB")


def shade(im, fn, strength):
    a = np.asarray(im.convert("RGB"), float)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    k = np.clip(fn(xx / w, yy / h), 0, 1)[..., None] * strength
    return Image.fromarray((a * (1 - k) + np.array((6, 10, 17)) * k).astype("uint8"))


def compose(src, out):
    out.mkdir(parents=True, exist_ok=True)

    def shot(n, w, h):
        return Image.open(src / f"art_{n}.png").convert("RGB").resize((w, h), Image.LANCZOS)

    im = shade(shot("header", 920, 430), lambda x, y: (1 - x / .55) * (1 - y / .75), .55)
    im = place(im, logo(410), 34, 34)
    im.save(out / "header_capsule_920x430.png")
    im.save(out / "library_header_920x430.png")
    im = shade(shot("main", 1232, 706), lambda x, y: (1 - x / .6) * (1 - y / .7), .5)
    place(im, logo(560), 48, 48).save(out / "main_capsule_1232x706.png")
    im = shade(shot("small", 462, 174), lambda x, y: 1.3 - x * 1.45, .9)
    lg = logo(318)
    place(im, lg, 16, (174 - lg.height) // 2).save(out / "small_capsule_462x174.png")
    im = shade(shot("tall", 748, 896), lambda x, y: 1 - y / .4, .5)
    place(im, logo(650), 49, 60).save(out / "vertical_capsule_748x896.png")
    im = shade(shot("library", 600, 900), lambda x, y: 1 - y / .4, .5)
    place(im, logo(520), 40, 66).save(out / "library_capsule_600x900.png")
    shot("hero", 3840, 1240).save(out / "library_hero_3840x1240.png")
    im = shot("page", 1438, 810).filter(ImageFilter.GaussianBlur(3))
    shade(im, lambda x, y: 0 * x + 1, .62).save(out / "page_background_1438x810.png")
    lg = logo(1280)
    lg.save(out / "library_logo_1280.png")


if __name__ == "__main__":
    src = pathlib.Path(sys.argv[2])
    if sys.argv[1] == "bg":
        src.mkdir(parents=True, exist_ok=True)
        for n, (w, h, line) in SIZES.items():
            background(w, h, line).save(src / f"bg_{n}.png")
    else:
        compose(src, pathlib.Path(sys.argv[3]))
