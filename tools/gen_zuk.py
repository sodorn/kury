#!/usr/bin/env python3
"""15.2.0 (JB1): furgonetka Paruvex jako Zuk.

Zrodlo: tools/zrodla/zuk_koncept.png (obrazek koncepcyjny wlasciciela).
Skrypt: wycina auto z bialego tla, odwraca (jedzie w prawo), zamienia czarny
kontur na braz (tools/pastel_raster.py) i maluje na boku logo: parowka
+ „PARUVEX” + „SP. Z O.O.” ciemnobrazowymi literami.

Wynik: assets/sprites/world/paruvex_zuk.png
Uruchomienie: python3 -I tools/gen_zuk.py
"""
import math
import sys
from pathlib import Path

import cairocffi as cairo
import cv2
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from pastel_raster import soften  # noqa: E402

SRC = ROOT / "tools/zrodla/zuk_koncept.png"
OUT = ROOT / "assets/sprites/world/paruvex_zuk.png"
FONT = ROOT / "assets/fonts/Baloo2-800.ttf"
TEXT = (0x4A / 255, 0x2C / 255, 0x1A / 255)      # ciemny braz
OUT_W = 560


def cut_out(path: Path) -> np.ndarray:
    bgr = cv2.imread(str(path), cv2.IMREAD_COLOR)
    rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
    white = (rgb.min(axis=2) > 235).astype(np.uint8)
    h, w = white.shape
    bg = np.zeros((h + 2, w + 2), np.uint8)
    fill = white.copy() * 255
    for seed in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        cv2.floodFill(fill, bg, seed, 128, 0, 0)
    alpha = np.where(fill == 128, 0, 255).astype(np.uint8)
    # Miekka krawedz.
    alpha = cv2.GaussianBlur(cv2.erode(alpha, np.ones((2, 2), np.uint8)), (3, 3), 0)
    ys, xs = np.where(alpha > 0)
    x0, x1, y0, y1 = xs.min() - 4, xs.max() + 5, ys.min() - 4, ys.max() + 5
    rgba = np.dstack([rgb, alpha])[y0:y1, x0:x1]
    return np.ascontiguousarray(rgba[:, ::-1])          # jedzie w prawo


def _bez(p0, p1, p2, p3, t):
    u = 1 - t
    return tuple(u ** 3 * a + 3 * u * u * t * b + 3 * u * t * t * c + t ** 3 * d
                 for a, b, c, d in zip(p0, p1, p2, p3))


def sausage(ctx: cairo.Context, cx: float, cy: float, length: float, thick: float) -> None:
    """Parowka jak z obrazka wlasciciela: pulchna, wygieta, z supelkami
    i naciesciami z grilla - czysta, „logowa” (jak z reklamy)."""
    half = length / 2
    p0, p1 = (cx - half, cy + thick * 0.22), (cx - half * 0.35, cy + thick * 0.45)
    p2, p3 = (cx + half * 0.35, cy + thick * 0.05), (cx + half, cy - thick * 0.40)
    n = 48
    pts, nrm, wid = [], [], []
    for i in range(n + 1):
        t = i / n
        x, y = _bez(p0, p1, p2, p3, t)
        xa, ya = _bez(p0, p1, p2, p3, max(0.0, t - 0.01))
        xb, yb = _bez(p0, p1, p2, p3, min(1.0, t + 0.01))
        dx, dy = xb - xa, yb - ya
        ln = math.hypot(dx, dy) or 1.0
        pts.append((x, y))
        nrm.append((dy / ln, -dx / ln))      # w gore
        wid.append(thick * 0.5 * (0.80 + 0.20 * math.sin(math.pi * t)))

    def body(scale: float = 1.0, shift: float = 0.0) -> None:
        top = [(x + nx * (w * scale - shift * w), y + ny * (w * scale - shift * w))
               for (x, y), (nx, ny), w in zip(pts, nrm, wid)]
        bot = [(x - nx * (w * scale + shift * w), y - ny * (w * scale + shift * w))
               for (x, y), (nx, ny), w in zip(pts, nrm, wid)]
        ctx.move_to(*top[0])
        for q in top[1:]:
            ctx.line_to(*q)
        # zaokraglony koniec prawy
        ex, ey = pts[-1]
        ang = math.atan2(nrm[-1][1], nrm[-1][0])
        ctx.arc(ex, ey, wid[-1] * scale, ang, ang + math.pi)
        for q in reversed(bot[:-1]):
            ctx.line_to(*q)
        sx, sy = pts[0]
        ang0 = math.atan2(-nrm[0][1], -nrm[0][0])
        ctx.arc(sx, sy, wid[0] * scale, ang0, ang0 + math.pi)
        ctx.close_path()

    # Kremowa naklejka (jak logo) pod wszystkim.
    body(1.0)
    ctx.set_source_rgba(0.98, 0.93, 0.80, 0.95)
    ctx.set_line_width(thick * 0.30)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    ctx.stroke()
    # Supelki.
    for idx, sgn in ((0, -1), (n, 1)):
        x, y = pts[idx]
        nx, ny = nrm[idx]
        tx, ty = -ny * sgn, nx * sgn          # na zewnatrz wzdluz osi
        base = (x + tx * wid[idx] * 0.75, y + ty * wid[idx] * 0.75)
        tip = (base[0] + tx * thick * 0.40, base[1] + ty * thick * 0.40)
        ctx.move_to(*base)
        ctx.line_to(tip[0] + nx * thick * 0.27, tip[1] + ny * thick * 0.27)
        ctx.line_to(tip[0] + tx * thick * 0.05, tip[1] + ty * thick * 0.05)
        ctx.line_to(tip[0] - nx * thick * 0.27, tip[1] - ny * thick * 0.27)
        ctx.close_path()
        ctx.set_line_join(cairo.LINE_JOIN_ROUND)
        ctx.set_source_rgb(*TEXT)
        ctx.set_line_width(thick * 0.09)
        ctx.stroke_preserve()
        ctx.set_source_rgb(0.87, 0.50, 0.38)
        ctx.fill()
    # Kontur, cialo, cien, blask.
    body(1.0)
    ctx.set_source_rgb(*TEXT)
    ctx.set_line_width(thick * 0.10)
    ctx.stroke_preserve()
    ctx.set_source_rgb(0.84, 0.43, 0.30)
    ctx.fill()
    body(0.55, shift=-0.38)
    ctx.set_source_rgba(0.68, 0.30, 0.21, 0.55)
    ctx.fill()
    body(0.62, shift=0.22)
    ctx.set_source_rgba(0.93, 0.58, 0.44, 0.85)
    ctx.fill()
    # Blask wzdluz gory.
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_source_rgba(1.0, 0.88, 0.78, 0.9)
    ctx.set_line_width(thick * 0.08)
    for i in range(6, n - 5):
        (x, y), (nx, ny), w = pts[i], nrm[i], wid[i]
        q = (x + nx * w * 0.62, y + ny * w * 0.62)
        ctx.line_to(*q) if i > 6 else ctx.move_to(*q)
    ctx.stroke()
    # Naciecia z grilla: jasne, z ciemnym brzegiem.
    for k in range(4):
        i = int(n * (0.30 + k * 0.12))
        (x, y), (nx, ny), w = pts[i], nrm[i], wid[i]
        tx, ty = ny, -nx
        a = (x + nx * w * 0.55 - tx * w * 0.15, y + ny * w * 0.55 - ty * w * 0.15)
        c = (x - nx * w * 0.05 + tx * w * 0.12, y - ny * w * 0.05 + ty * w * 0.12)
        mid = (x + nx * w * 0.25 + tx * w * 0.12, y + ny * w * 0.25 + ty * w * 0.12)
        for col, lw in (((0.50, 0.22, 0.15), 0.13), ((0.99, 0.84, 0.70), 0.06)):
            ctx.move_to(*a)
            ctx.curve_to(*mid, *mid, *c)
            ctx.set_source_rgb(*col)
            ctx.set_line_width(thick * lw)
            ctx.stroke()


def text_center(ctx: cairo.Context, face, text: str, size: float, cx: float, y: float,
                spacing: float = 0.0) -> None:
    ctx.set_font_face(face)
    ctx.set_font_size(size)
    widths = [ctx.text_extents(ch)[4] for ch in text]
    total = sum(widths) + spacing * (len(text) - 1)
    x = cx - total / 2
    for ch, adv in zip(text, widths):
        ctx.move_to(x, y)
        ctx.text_path(ch)
        x += adv + spacing
    # Kremowa obwodka pod literami - czytelnosc na brudnej zolci.
    ctx.set_source_rgba(0.98, 0.93, 0.80, 0.9)
    ctx.set_line_width(size * 0.10)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    ctx.stroke_preserve()
    ctx.set_source_rgb(*TEXT)
    ctx.fill()


def load_face():
    # cairo nie wczytuje TTF z pliku bez FreeType - uzywamy fontconfig.
    import subprocess
    subprocess.run(["mkdir", "-p", str(Path.home() / ".fonts")], check=True)
    dst = Path.home() / ".fonts" / FONT.name
    if not dst.exists():
        dst.write_bytes(FONT.read_bytes())
        subprocess.run(["fc-cache", "-f"], check=False, capture_output=True)
    return cairo.ToyFontFace("Baloo 2", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)


def main() -> None:
    van = soften(cut_out(SRC))
    h, w = van.shape[:2]
    # Bok skrzyni (po odwroceniu): x 0.05-0.58 szerokosci, y 0.10-0.72 wysokosci.
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    ctx = cairo.Context(surf)
    face = load_face()
    cx = w * 0.315
    sausage(ctx, cx, h * 0.27, w * 0.30, h * 0.14)
    text_center(ctx, face, "PARUVEX", h * 0.19, cx, h * 0.53, spacing=w * 0.004)
    text_center(ctx, face, "SP. Z O.O.", h * 0.10, cx, h * 0.66, spacing=w * 0.002)
    surf.flush()
    buf = np.ndarray((h, w, 4), np.uint8, surf.get_data()).copy()   # BGRA premultiplied
    la = buf[..., 3:4].astype(np.float32) / 255.0
    logo = buf[..., [2, 1, 0]].astype(np.float32)                   # premnozone
    # Lekko „wymalowane” na blasze: 92% krycia, przyciete do auta.
    la = la * 0.92 * (van[..., 3:4] / 255.0)
    base = van[..., :3].astype(np.float32)
    rgb = base * (1 - la) + logo * 0.92 * (van[..., 3:4] / 255.0)
    out = np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), van[..., 3]])
    scale = OUT_W / w
    out = cv2.resize(out, (OUT_W, round(h * scale)), interpolation=cv2.INTER_AREA)
    cv2.imwrite(str(OUT), cv2.cvtColor(out, cv2.COLOR_RGBA2BGRA))
    print(OUT, out.shape)


if __name__ == "__main__":
    main()
