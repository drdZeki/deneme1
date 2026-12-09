#!/usr/bin/env python3
"""Oyun içinden render edilen karakter görüntüsünden uygulama ikonlarını üretir.

Kullanım:
  1) Godot ile şeffaf karakter görüntüsü al:
     godot --path . --resolution 512x512 -- --scene=icon --fg --nosave --shots=1.5:/tmp/icon_fg.png
  2) python3 tools/make_icon.py /tmp/icon_fg.png
Üretilenler: icon.png (512), assets/icon_fg.png ve assets/icon_bg.png (Android uyarlanabilir ikon, 432).
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def background(size):
    """Gökyüzü mavisi radyal degrade + kar taneleri + alt kısımda karlı tepe."""
    img = Image.new("RGBA", (size, size))
    px = img.load()
    top, bottom = (92, 170, 245), (34, 104, 214)
    cx, cy = size * 0.5, size * 0.38
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - cx, y - cy) / (size * 0.75)
            t = min(1.0, max(0.0, d))
            px[x, y] = lerp(top, bottom, t) + (255,)
    dr = ImageDraw.Draw(img)
    # Işık halesi
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    r = size * 0.36
    gd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(200, 235, 255, 90))
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.08))
    img = Image.alpha_composite(img, glow)
    dr = ImageDraw.Draw(img)
    rng = random.Random(7)
    for _ in range(int(size * 0.09)):
        x, y = rng.uniform(0, size), rng.uniform(0, size * 0.8)
        rr = rng.uniform(size * 0.004, size * 0.012)
        a = rng.randint(120, 230)
        dr.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(255, 255, 255, a))
    # Karlı tepeler
    hill = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hill)
    hd.ellipse([-size * 0.35, size * 0.74, size * 0.75, size * 1.5], fill=(214, 230, 250, 255))
    hd.ellipse([size * 0.3, size * 0.78, size * 1.4, size * 1.6], fill=(236, 244, 255, 255))
    img = Image.alpha_composite(img, hill)
    return img


def fit_char(fg, box, size, anchor_y):
    """Karakteri kırpıp verilen kutuya ölçekler."""
    bb = fg.getbbox()
    ch = fg.crop(bb)
    s = box / max(ch.width, ch.height)
    ch = ch.resize((int(ch.width * s), int(ch.height * s)), Image.LANCZOS)
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    x = (size - ch.width) // 2
    y = int(anchor_y - ch.height)
    # Yumuşak kontur gölgesi (ikon küçükken okunurluk için)
    sh = Image.new("RGBA", ch.size, (10, 40, 90, 0))
    sh.putalpha(ch.getchannel("A").point(lambda v: int(v * 0.45)))
    sh_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sh_layer.paste(sh, (x + int(size * 0.012), y + int(size * 0.02)), sh)
    sh_layer = sh_layer.filter(ImageFilter.GaussianBlur(size * 0.012))
    layer = Image.alpha_composite(layer, sh_layer)
    layer.paste(ch, (x, y), ch)
    return layer


def rounded_mask(size, radius):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)
    return m


def main():
    src = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/icon_fg.png")
    fg = Image.open(src).convert("RGBA")

    # Ana ikon (512, yuvarlatılmış kare)
    S = 512
    icon = background(S)
    icon = Image.alpha_composite(icon, fit_char(fg, int(S * 0.86), S, S * 0.97))
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(icon, (0, 0), rounded_mask(S, int(S * 0.2)))
    out.save(ROOT / "icon.png")

    # Android uyarlanabilir ikon katmanları (432; görünür güvenli alan ortadaki ~%66)
    A = 432
    background(A).convert("RGB").save(ROOT / "assets" / "icon_bg.png")
    fit_char(fg, int(A * 0.6), A, A * 0.83).save(ROOT / "assets" / "icon_fg.png")
    print("ikonlar üretildi")


if __name__ == "__main__":
    main()
