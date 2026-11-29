#!/usr/bin/env python3
"""Rysunki psow rasowych (13.3.0, wlasciciel 29.11).

- Owczarek niemiecki: czarno-podpalany (czarne siodlo i maska, ciemnorude
  nogi, piers i policzki), kanciasty, zgrabny, z klasa - stojace spiczaste
  uszy, opadajacy zad, katowane tylne nogi.
- Kangal: duzy, jasny plowy, czarna maska i czarne opadajace uszy, ogon
  zakrecony nad grzbietem, kolczatka na szyi.

Kazdy pies: postawa (stand) i skok (leap). Pies patrzy W PRAWO (dog.gd
odwraca sprajt przy biegu w lewo). Bez filtrow SVG (ThorVG ich nie ma).

Uruchom: python3 tools/gen_dogs.py
"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "sprites" / "animals"


def pts(points, dx=0.0, dy=0.0):
    return " ".join(f"{x + dx:.1f},{y + dy:.1f}" for x, y in points)


def poly(points, fill, extra=""):
    return f'<polygon points="{pts(points)}" fill="{fill}" {extra}/>'


def rot(points, cx, cy, deg):
    import math
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    out = []
    for x, y in points:
        x0, y0 = x - cx, y - cy
        out.append((cx + x0 * c - y0 * s, cy + x0 * s + y0 * c))
    return out


def grow(points, cx, cy, k):
    return [(cx + (x - cx) * k, cy + (y - cy) * k) for x, y in points]


# ------------------------------------------------------------------ owczarek

SH_W, SH_H = 262, 150
SH_INK = "#24180F"
BLACK = "#1E1B19"
BLACK_HI = "#3A332D"
TAN = "#A4501E"       # ciemnorudy podpal
TAN_HI = "#C46A2C"
TAN_DARK = "#7E3A15"


def shepherd(leap: bool) -> str:
    # Nogi: (punkty, kolor, punkt obrotu, kat w skoku)
    rear_far = [(62, 70), (86, 74), (84, 98), (74, 114), (78, 136), (66, 139), (58, 116), (62, 96)]
    front_far = [(156, 84), (170, 86), (170, 134), (174, 137), (160, 139), (158, 132)]
    rear_near = [(66, 66), (100, 72), (98, 96), (86, 110), (90, 132), (102, 134), (102, 140),
                 (76, 140), (74, 112), (64, 92)]
    front_near = [(146, 82), (166, 84), (164, 130), (174, 133), (174, 140), (148, 140), (150, 130)]
    if leap:
        rear_far = rot(rear_far, 74, 76, 38)
        rear_near = rot(rear_near, 80, 74, 42)
        front_far = rot(front_far, 164, 86, -48)
        front_near = rot(front_near, 156, 84, -52)
    body = [(152, 44), (128, 46), (96, 52), (66, 58), (52, 66), (56, 84), (74, 92), (98, 96),
            (130, 98), (160, 100), (176, 86), (182, 70), (184, 58), (172, 40)]
    saddle = [(158, 44), (128, 45), (96, 51), (66, 57), (54, 66), (64, 76), (96, 80),
              (128, 78), (150, 72), (166, 58)]
    chest = [(160, 100), (176, 86), (182, 70), (172, 74), (162, 88), (148, 96)]
    tail = [(56, 62), (40, 72), (26, 92), (22, 114), (30, 120), (36, 104), (46, 86), (60, 74)]
    tail_tan = [(26, 104), (22, 114), (30, 120), (34, 110)]
    if leap:
        tail = rot(tail, 56, 64, 52)
        tail_tan = rot(tail_tan, 56, 64, 52)
    head = [(170, 34), (184, 28), (200, 28), (214, 34), (232, 40), (240, 46), (236, 52),
            (216, 56), (200, 60), (186, 66), (176, 60), (170, 46)]
    mask = [(208, 34), (232, 40), (240, 46), (236, 52), (216, 56), (206, 50)]
    cheek = [(184, 44), (204, 46), (204, 56), (190, 62), (182, 56)]
    brow = [(196, 34), (204, 34), (202, 38)]
    ear_far = [(172, 34), (174, 6), (188, 30)]
    ear_near = [(182, 32), (190, 2), (202, 28)]
    ear_inner = [(186, 28), (190, 10), (196, 27)]
    collar = [(170, 50), (180, 46), (186, 66), (178, 70)]
    # Glowa troche wieksza i wyzej - dumna postawa.
    head, mask, cheek, brow, ear_far, ear_near, ear_inner = [
        grow(p, 178, 52, 1.12) for p in (head, mask, cheek, brow, ear_far, ear_near, ear_inner)]

    lift = -10 if leap else 0
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{SH_W}" height="{SH_H}" viewBox="0 0 {SH_W} {SH_H}">',
        "  <!-- Owczarek niemiecki (13.3.0): czarno-podpalany, kanciasty. Generator: tools/gen_dogs.py -->",
        '  <defs>',
        '    <linearGradient id="shTan" x1="0" y1="0" x2="0" y2="1">',
        f'      <stop offset="0" stop-color="{TAN_HI}"/><stop offset="1" stop-color="{TAN_DARK}"/>',
        '    </linearGradient>',
        '    <linearGradient id="shBlack" x1="0" y1="0" x2="0" y2="1">',
        f'      <stop offset="0" stop-color="{BLACK_HI}"/><stop offset="1" stop-color="{BLACK}"/>',
        '    </linearGradient>',
        '  </defs>',
        f'  <ellipse cx="124" cy="143" rx="{70 if leap else 88}" ry="6" fill="#4F6B3A" fill-opacity="0.28"/>',
        f'  <g stroke="{SH_INK}" stroke-width="4" stroke-linejoin="round" transform="translate(0 {lift})">',
        "    " + poly(tail, "url(#shBlack)"),
        "    " + poly(tail_tan, TAN, 'stroke="none"'),
        "    " + poly(rear_far, TAN_DARK),
        "    " + poly(front_far, TAN_DARK),
        "    " + poly(body, "url(#shTan)"),
        "    " + poly(saddle, "url(#shBlack)", 'stroke="none"'),
        "    " + poly(chest, TAN_HI, 'stroke="none"'),
        "    " + poly(rear_near, "url(#shTan)"),
        "    " + poly(front_near, "url(#shTan)"),
        "    " + poly(ear_far, BLACK),
        "    " + poly(head, "url(#shTan)"),
        "    " + poly(collar, "#2B4A7A"),
        "    " + poly(ear_near, "url(#shBlack)"),
        "    " + poly(ear_inner, "#5A3A2A", 'stroke="none"'),
        "    " + poly(mask, BLACK, 'stroke="none"'),
        "    " + poly(cheek, TAN_HI, 'stroke="none"'),
        "    " + poly(brow, TAN_HI, 'stroke="none"'),
        # oko, nos, linia pyska
        "    " + poly(grow([(200, 40), (208, 38), (206, 43)], 178, 52, 1.12), "#120C08", 'stroke="none"'),
        "    " + poly(grow([(234, 40), (242, 44), (238, 49)], 178, 52, 1.12), "#0C0A09", 'stroke="none"'),
        "  </g>",
        "</svg>",
    ]
    return "\n".join(parts) + "\n"


# ------------------------------------------------------------------ kangal

KG_W, KG_H = 310, 176
KG_INK = "#3A2A18"
FAWN = "#E3C793"
FAWN_HI = "#F1DDB3"
FAWN_DARK = "#C9A76C"
MASK = "#22201E"


def kangal(leap: bool) -> str:
    rear_far = [(70, 82), (100, 86), (98, 116), (88, 132), (92, 160), (78, 163), (72, 134), (72, 110)]
    front_far = [(186, 100), (204, 100), (204, 158), (208, 162), (190, 164), (188, 156)]
    rear_near = [(72, 78), (114, 84), (112, 114), (100, 128), (104, 154), (118, 156), (118, 164),
                 (88, 164), (86, 130), (74, 106)]
    front_near = [(172, 96), (198, 98), (196, 154), (208, 157), (208, 164), (174, 164), (176, 154)]
    if leap:
        rear_far = rot(rear_far, 86, 88, 34)
        rear_near = rot(rear_near, 92, 86, 38)
        front_far = rot(front_far, 196, 100, -44)
        front_near = rot(front_near, 186, 98, -48)
    # Masywny, prosty grzbiet, gleboka piers.
    body = [(180, 46), (146, 48), (104, 52), (72, 58), (58, 72), (62, 98), (84, 108), (120, 112),
            (160, 116), (194, 116), (210, 98), (216, 78), (214, 60), (200, 44)]
    back_shade = [(180, 47), (146, 49), (104, 53), (72, 59), (62, 70), (100, 66), (150, 62), (196, 56)]
    belly_light = [(84, 106), (120, 110), (160, 114), (190, 114), (160, 104), (120, 100)]
    # Ogon zakrecony nad grzbietem (charakterystyczny dla kangala).
    tail = [(66, 62), (54, 44), (52, 22), (66, 10), (86, 12), (94, 26), (84, 38), (74, 30),
            (70, 22), (64, 30), (70, 46), (78, 56)]
    if leap:
        tail = rot(tail, 66, 62, 18)
    neck = [(198, 46), (220, 38), (236, 60), (226, 88), (210, 96), (200, 74)]
    head = [(212, 26), (232, 18), (252, 22), (266, 34), (280, 40), (284, 50), (276, 60),
            (256, 64), (238, 66), (224, 62), (212, 48)]
    mask = [(246, 26), (266, 34), (280, 40), (284, 50), (276, 60), (256, 64), (240, 60),
            (238, 44)]
    ear = [(220, 26), (236, 22), (240, 34), (234, 54), (224, 50), (218, 38)]
    collar = [(204, 50), (222, 42), (232, 70), (214, 78)]
    spikes = [[(206, 52), (198, 50), (206, 58)], [(212, 62), (204, 64), (212, 68)],
              [(218, 74), (212, 80), (220, 78)], [(226, 46), (232, 40), (230, 50)]]
    # Kangal ma wielka, ciezka glowe.
    head, mask, ear = [grow(p, 214, 56, 1.22) for p in (head, mask, ear)]

    lift = -12 if leap else 0
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{KG_W}" height="{KG_H}" viewBox="0 0 {KG_W} {KG_H}">',
        "  <!-- Kangal (13.3.0): duzy, jasny plowy, czarna maska i uszy, ogon nad grzbietem,",
        "       kolczatka. Generator: tools/gen_dogs.py -->",
        '  <defs>',
        '    <linearGradient id="kgFawn" x1="0" y1="0" x2="0" y2="1">',
        f'      <stop offset="0" stop-color="{FAWN_HI}"/><stop offset="1" stop-color="{FAWN_DARK}"/>',
        '    </linearGradient>',
        '  </defs>',
        f'  <ellipse cx="146" cy="168" rx="{82 if leap else 104}" ry="7" fill="#4F6B3A" fill-opacity="0.28"/>',
        f'  <g stroke="{KG_INK}" stroke-width="4.5" stroke-linejoin="round" transform="translate(0 {lift})">',
        "    " + poly(rear_far, FAWN_DARK),
        "    " + poly(front_far, FAWN_DARK),
        "    " + poly(tail, "url(#kgFawn)"),
        "    " + poly(body, "url(#kgFawn)"),
        "    " + poly(back_shade, "#CFAE74", 'stroke="none"'),
        "    " + poly(belly_light, FAWN_HI, 'stroke="none"'),
        "    " + poly(rear_near, "url(#kgFawn)"),
        "    " + poly(front_near, "url(#kgFawn)"),
        "    " + poly(neck, "url(#kgFawn)"),
        "    " + poly(collar, "#4A3220"),
    ]
    for sp in spikes:
        parts.append("    " + poly(sp, "#D9DDE2", 'stroke="#6A6E74" stroke-width="2"'))
    parts += [
        "    " + poly(head, "url(#kgFawn)"),
        "    " + poly(mask, MASK, 'stroke="none"'),
        "    " + poly(ear, MASK),
        "    " + poly(grow([(244, 34), (252, 32), (250, 38)], 214, 56, 1.22), "#F3E2B8", 'stroke="none"'),
        "    " + poly(grow([(278, 42), (286, 46), (282, 52)], 214, 56, 1.22), "#0A0908", 'stroke="none"'),
        "  </g>",
        "</svg>",
    ]
    return "\n".join(parts) + "\n"


def main() -> None:
    files = {
        "dog_shepherd.svg": shepherd(False),
        "dog_shepherd_leap.svg": shepherd(True),
        "dog_kangal.svg": kangal(False),
        "dog_kangal_leap.svg": kangal(True),
    }
    for name, text in files.items():
        (OUT / name).write_text(text, encoding="utf-8")
        print("zapisano", OUT / name)


if __name__ == "__main__":
    main()
