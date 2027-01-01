#!/usr/bin/env python3
"""Render the Audenic silver mark to PNGs (transparent + launcher icons).

The vector master is assets/brand/logo/svg/audenic-mark.svg; this script draws
the same geometry with Pillow (high-quality silver gradient + anti-aliasing) and
emits every raster the app needs: brand assets, Android launcher (legacy +
adaptive foreground/monochrome) and the full iOS AppIcon set.
"""
import json, math, os
from PIL import Image, ImageDraw

RES = getattr(Image, "Resampling", Image).LANCZOS
SS = 4                      # supersample factor for anti-aliasing
V = 512                     # design viewBox
S = V * SS                  # supersampled canvas

DARK = (11, 11, 18)
SILVER_STOPS = [
    (0.0, (252, 252, 255)),
    (0.3, (220, 222, 230)),
    (0.5, (176, 178, 190)),
    (0.7, (238, 240, 245)),
    (1.0, (146, 148, 160)),
]

# geometry (in 512 space) — a wider, cleaner, better-balanced "A"
APEX = (256, 92)
LFOOT = (136, 452)
RFOOT = (376, 452)
WAVE_X0, WAVE_X1, WAVE_Y, WAVE_AMP, WAVE_HUMP = 172, 340, 318, 12, 34
LEG_IN, LEG_OUT = 52, 60
WAVE_IN, WAVE_OUT = 22, 30
APEX_IN, APEX_OUT = 20, 26
FOOT_IN, FOOT_OUT = 26, 30


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def grad_color(stops, t):
    t = max(0.0, min(1.0, t))
    for i in range(len(stops) - 1):
        o0, c0 = stops[i]
        o1, c1 = stops[i + 1]
        if t <= o1:
            tt = (t - o0) / (o1 - o0) if o1 > o0 else 0.0
            return lerp(c0, c1, tt)
    return stops[-1][1]


def vgrad(size, stops):
    w, h = size
    im = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        d.line([(0, y), (w, y)], fill=grad_color(stops, y / (h - 1)))
    return im


def wave_points():
    pts = []
    x = WAVE_X0
    while x <= WAVE_X1 + 0.001:
        y = WAVE_Y - WAVE_AMP * abs(math.sin(math.pi * (x - WAVE_X0) / WAVE_HUMP))
        pts.append((x * SS, y * SS))
        x += 0.5
    return pts


def draw_mask(widths, radii):
    """Build an L-mode mask of the mark at the given stroke widths / radii."""
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    leg_w, wave_w = widths
    apex_r, foot_r = radii
    d.line([APEX, LFOOT], fill=255, width=int(leg_w * SS), joint="curve")
    d.line([APEX, RFOOT], fill=255, width=int(leg_w * SS), joint="curve")
    d.line(wave_points(), fill=255, width=int(wave_w * SS), joint="curve")
    for cx, cy in (APEX,):
        r = apex_r * SS
        d.ellipse([cx * SS - r, cy * SS - r, cx * SS + r, cy * SS + r], fill=255)
    for cx, cy in (LFOOT, RFOOT):
        r = foot_r * SS
        d.ellipse([cx * SS - r, cy * SS - r, cx * SS + r, cy * SS + r], fill=255)
    return m


def build_logo():
    mask_out = draw_mask((LEG_OUT, WAVE_OUT), (APEX_OUT, FOOT_OUT))
    mask_in = draw_mask((LEG_IN, WAVE_IN), (APEX_IN, FOOT_IN))
    silver = vgrad((S, S), SILVER_STOPS).convert("RGBA")

    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    base.paste(Image.new("RGBA", (S, S), DARK + (255,)), (0, 0), mask_out)
    base.paste(silver, (0, 0), mask_in)

    sheen = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(sheen).line(
        [(248 * SS, 128 * SS), (150 * SS, 424 * SS)],
        fill=(255, 255, 255, 100), width=int(8 * SS))
    base = Image.alpha_composite(base, sheen)
    logo = base.resize((V, V), RES)

    sil = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sil.paste(Image.new("RGBA", (S, S), (255, 255, 255, 255)), (0, 0), mask_in)
    silhouette = sil.resize((V, V), RES)
    return logo, silhouette


def launcher(size, logo):
    bg = vgrad((size, size), [(0.0, (22, 22, 32)), (1.0, (8, 8, 14))]).convert("RGBA")
    lg = logo.resize((int(size * 0.66), int(size * 0.66)), RES)
    bg.alpha_composite(lg, ((size - lg.width) // 2, (size - lg.height) // 2))
    return bg


def centered(size, art, frac):
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    a = art.resize((int(size * frac), int(size * frac)), RES)
    out.alpha_composite(a, ((size - a.width) // 2, (size - a.height) // 2))
    return out


def save(im, path):
    d = os.path.dirname(path)
    if d:
        os.makedirs(d, exist_ok=True)
    im.save(path)
    print("wrote", path, im.size)


def main():
    logo, silhouette = build_logo()

    # --- brand assets (transparent) ---
    bp = "assets/brand/logo/png"
    for name, art in (("audenic-mark", logo), ("audenic-mark-white", silhouette)):
        save(art.resize((128, 128), RES), f"{bp}/{name}@1x.png")
        save(art.resize((256, 256), RES), f"{bp}/{name}@2x.png")
        save(art.resize((512, 512), RES), f"{bp}/{name}@4x.png")

    # --- flutter_launcher_icons sources (keep the repo config reproducible) ---
    save(launcher(1024, logo), "icon.png")
    save(launcher(1024, logo), "icon_android.png")
    save(centered(1024, logo, 0.62), "icon_foreground_android.png")

    # --- Android legacy launcher ---
    legacy = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    for d, n in legacy.items():
        save(launcher(n, logo), f"android/app/src/main/res/mipmap-{d}/ic_launcher.png")

    # --- Android adaptive foreground + monochrome (108dp) ---
    adaptive = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}
    for d, n in adaptive.items():
        save(centered(n, logo, 0.62), f"android/app/src/main/res/drawable-{d}/ic_launcher_foreground.png")
        save(centered(n, silhouette, 0.62), f"android/app/src/main/res/drawable-{d}/ic_launcher_monochrome.png")

    # --- iOS AppIcon set (from Contents.json) ---
    cj = json.load(open("ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json"))
    for img in cj["images"]:
        f = img.get("filename")
        if not f:
            continue
        px = int(round(float(img["size"].split("x")[0]) * float(img["scale"].rstrip("x"))))
        save(launcher(px, logo), f"ios/Runner/Assets.xcassets/AppIcon.appiconset/{f}")

    print("done")


if __name__ == "__main__":
    main()
