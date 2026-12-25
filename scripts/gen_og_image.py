#!/usr/bin/env python3
"""Render site/og-image.png (1200x630) — the cabol.dev social card.

Thirteen floppy disks (one per CABOL-family language) under a Turbo·CABOL
masthead, matching site/index.html (accents, names, extensions).
Run: python3 scripts/gen_og_image.py
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "site" / "og-image.png"
W, H = 1200, 630

INK = (13, 13, 13)
PAPER = (243, 236, 220)
CARD = (255, 253, 246)
HOT = (215, 38, 27)
YELLOW = (255, 210, 63)
SHUTTER = (220, 220, 220)

LANGS = [
    ("CABOL", ".cabol", (255, 210, 63)),
    ("PasCard", ".pascard", (90, 209, 255)),
    ("AdaBasic", ".abas", (125, 255, 122)),
    ("CardaLog", ".clog", (255, 122, 217)),
    ("Karda", ".karda", (255, 155, 61)),
    ("uplC", ".upc", (92, 225, 230)),
    ("CardaQL", ".upql", (167, 139, 250)),
    ("SPADA", ".ada", (224, 52, 43)),
    ("Forthano", ".4th", (255, 179, 0)),
    ("LamAda", ".lama", (30, 136, 229)),
    ("LinAda", ".lina", (67, 160, 71)),
    ("AdaTalk", ".atalk", (142, 36, 170)),
    ("Obj-uplC", ".m", (255, 77, 109)),
]

FONT_CANDIDATES = {
    "black": ["/System/Library/Fonts/Supplemental/Arial Black.ttf",
              "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"],
    "bold": ["/System/Library/Fonts/Supplemental/Arial Bold.ttf",
             "/System/Library/Fonts/Supplemental/Arial.ttf",
             "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"],
    "mono": ["/System/Library/Fonts/Supplemental/Andale Mono.ttf",
             "/System/Library/Fonts/Menlo.ttc",
             "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf",
             "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"],
}


def font(kind, size):
    for path in FONT_CANDIDATES[kind]:
        if Path(path).is_file():
            return ImageFont.truetype(path, size)
    raise SystemExit(f"no font for {kind!r}; looked in {FONT_CANDIDATES[kind]}")


def centered(draw, cx, y, text, fnt, fill):
    draw.text((cx, y), text, font=fnt, fill=fill, anchor="mt")


def floppy(draw, x, y, w, h, name, ext, accent, name_font, ext_font):
    # body + hard shadow
    draw.rounded_rectangle([x + 6, y + 6, x + w + 6, y + h + 6], radius=8, fill=INK)
    draw.rounded_rectangle([x, y, x + w, y + h], radius=8, fill=(25, 25, 25), outline=INK, width=4)
    # shutter
    sx0, sx1 = x + w * 0.22, x + w * 0.78
    draw.rectangle([sx0, y - 2, sx1, y + 30], fill=SHUTTER, outline=INK, width=3)
    draw.rectangle([x + w * 0.52, y + 3, x + w * 0.62, y + 22], fill=(25, 25, 25))
    # label
    lx0, lx1 = x + 10, x + w - 10
    ly0, ly1 = y + h - 62, y + h - 2
    draw.rectangle([lx0, ly0, lx1, ly1], fill=CARD, outline=INK, width=3)
    draw.rectangle([lx0 + 2, ly0 + 2, lx1 - 2, ly0 + 14], fill=accent)
    centered(draw, x + w / 2, ly0 + 20, name, name_font, INK)
    centered(draw, x + w / 2, ly0 + 42, ext, ext_font, INK)


def main():
    img = Image.new("RGB", (W, H), PAPER)
    d = ImageDraw.Draw(img)
    # dot grid (matches --dots in site/index.html)
    for gy in range(7, H, 14):
        for gx in range(7, W, 14):
            d.ellipse([gx - 1, gy - 1, gx + 1, gy + 1], fill=(214, 204, 178))
    # frame
    d.rectangle([14, 14, W - 14, H - 14], outline=INK, width=6)

    f_mast = font("black", 84)
    f_price = font("mono", 26)
    f_sub = font("bold", 29)
    f_name = font("black", 20)
    f_ext = font("mono", 17)
    f_bottom = font("black", 34)
    f_small = font("mono", 21)
    f_burst = font("black", 25)

    # masthead: Turbo · CABOL (dot vertically centered on cap-height midline)
    d.text((48, 36), "Turbo", font=f_mast, fill=INK, anchor="lt")
    tw = d.textlength("Turbo", font=f_mast)
    cb = d.textbbox((48, 36), "CABOL", font=f_mast, anchor="lt")
    mid_y = round((cb[1] + cb[3]) / 2)
    dot_cx = round(48 + tw + 26)
    dot_r = 11
    d.ellipse([dot_cx - dot_r, mid_y - dot_r, dot_cx + dot_r, mid_y + dot_r],
              fill=HOT, outline=INK, width=3)
    d.text((48 + tw + 52, 36), "CABOL", font=f_mast, fill=YELLOW, anchor="lt",
           stroke_width=2, stroke_fill=INK)
    # price tag
    tag = "ADA 0.00 · v0.9.0"
    tw2 = d.textlength(tag, font=f_price)
    d.rectangle([W - 48 - tw2 - 24, 52, W - 48, 96], fill=INK)
    d.text((W - 48 - tw2 - 12, 60), tag, font=f_price, fill=PAPER, anchor="lt")

    d.text((50, 140), "THE CARDANO BUSINESS ORIENTED LANGUAGE FAMILY", font=f_sub, fill=INK, anchor="lt")

    # 13 floppies, 7 + 6 in two crisp rows (second row centered)
    tw_, th_, gap_x, gap_y = 152, 118, 14, 16
    x0 = (W - (7 * tw_ + 6 * gap_x)) // 2
    y0 = 188
    for i, (name, ext, accent) in enumerate(LANGS):
        row, col = divmod(i, 7)
        xoff = (tw_ + gap_x) // 2 if row == 1 else 0
        floppy(d, x0 + xoff + col * (tw_ + gap_x), y0 + row * (th_ + gap_y),
               tw_, th_, name, ext, accent, f_name, f_ext)

    # bottom copy (left of the burst)
    d.text((50, 486), "13 LANGUAGES → UPLC (PLUTUS V3)", font=f_bottom, fill=INK, anchor="lt")
    d.text((50, 534), "cabol.dev · turbo.cabol.dev · @angerman", font=f_small, fill=INK, anchor="lt")
    d.text((50, 562), "COBOL · Pascal · BASIC · Prolog · APL/K · SQL-92 · C · SPARK/Ada",
           font=f_small, fill=INK, anchor="lt")
    d.text((50, 586), "Forth · Scheme · linear ownership · Smalltalk-80 · Objective-C", font=f_small, fill=INK, anchor="lt")

    # crimson starburst badge, bottom-right, clear of the floppy rows
    cx, cy = 1042, 534
    pts = []
    for k in range(28):
        r = 66 if k % 2 == 0 else 52
        a = k * math.pi / 14 + 0.11
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    d.polygon(pts, fill=HOT, outline=INK)
    centered(d, cx, cy - 28, "13", font("black", 40), (255, 255, 255))
    centered(d, cx, cy + 16, "LANGUAGES", font("black", 12), (255, 255, 255))

    img.save(OUT, optimize=True)
    print(f"wrote {OUT} {img.size[0]}x{img.size[1]} {OUT.stat().st_size} bytes")


if __name__ == "__main__":
    sys.exit(main())
