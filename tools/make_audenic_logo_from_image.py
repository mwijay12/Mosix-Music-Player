#!/usr/bin/env python3
"""Build the Audenic app logo + brand assets from the supplied mark image.

The source is the silver mark the user provided (transparent PNG). This crops it
to its content, then emits the brand PNGs (silver + white silhouette) and every
launcher icon (Android legacy + adaptive foreground/monochrome, iOS AppIcon set)
composited on the Audenic dark field.
"""
import json, os
from PIL import Image, ImageDraw

RES = getattr(Image, "Resampling", Image).LANCZOS
SRC = "assets/brand/logo/png/audenic-mark-source.png"
DARK_TOP, DARK_BOT = (22, 22, 32), (8, 8, 14)


def crop_mark(im):
    a = im.getchannel("A")
    box = a.getbbox()
    return im.crop(box) if box else im


def fit(art, box):
    """Scale art (RGBA) to fit inside box x box, preserving aspect."""
    scale = box / max(art.width, art.height)
    return art.resize((max(1, round(art.width * scale)), max(1, round(art.height * scale))), RES)


def paste_center(base, art):
    base.alpha_composite(art, ((base.width - art.width) // 2, (base.height - art.height) // 2))


def vgrad(size, top, bot):
    im = Image.new("RGB", size)
    d = ImageDraw.Draw(im)
    for y in range(size[1]):
        t = y / (size[1] - 1)
        c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3))
        d.line([(0, y), (size[0], y)], fill=c)
    return im.convert("RGBA")


def launcher(size, mark):
    bg = vgrad((size, size), DARK_TOP, DARK_BOT)
    paste_center(bg, fit(mark, int(size * 0.66)))
    return bg


def centered(size, art, frac):
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    paste_center(out, fit(art, int(size * frac)))
    return out


def save(im, path):
    d = os.path.dirname(path)
    if d:
        os.makedirs(d, exist_ok=True)
    im.save(path)
    print("wrote", path, im.size)


def main():
    src = Image.open(SRC).convert("RGBA")
    mark = crop_mark(src)
    # white silhouette (for tinting on any surface / monochrome)
    alpha = mark.getchannel("A")
    silhouette = Image.new("RGBA", mark.size, (255, 255, 255, 255))
    silhouette.putalpha(alpha)

    bp = "assets/brand/logo/png"
    for name, art in (("audenic-mark", mark), ("audenic-mark-white", silhouette)):
        save(centered(128, art, 0.92), f"{bp}/{name}@1x.png")
        save(centered(256, art, 0.92), f"{bp}/{name}@2x.png")
        save(centered(512, art, 0.92), f"{bp}/{name}@4x.png")

    # flutter_launcher_icons sources
    save(launcher(1024, mark), "icon.png")
    save(launcher(1024, mark), "icon_android.png")
    save(centered(1024, mark, 0.62), "icon_foreground_android.png")

    legacy = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    for d, n in legacy.items():
        save(launcher(n, mark), f"android/app/src/main/res/mipmap-{d}/ic_launcher.png")

    adaptive = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}
    for d, n in adaptive.items():
        save(centered(n, mark, 0.62), f"android/app/src/main/res/drawable-{d}/ic_launcher_foreground.png")
        save(centered(n, silhouette, 0.62), f"android/app/src/main/res/drawable-{d}/ic_launcher_monochrome.png")

    cj = json.load(open("ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json"))
    for img in cj["images"]:
        f = img.get("filename")
        if not f:
            continue
        px = int(round(float(img["size"].split("x")[0]) * float(img["scale"].rstrip("x"))))
        save(launcher(px, mark), f"ios/Runner/Assets.xcassets/AppIcon.appiconset/{f}")
    print("done")


if __name__ == "__main__":
    main()
