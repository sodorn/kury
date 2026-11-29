#!/usr/bin/env python3
"""13.5.0 (wlasciciel 29.11, ZADANIA E1): kazdy z 10 poziomow kurnika,
magazynu i inkubatora ma wlasny rysunek, pasujacy do nazwy z
data/rozbudowy.json - od budy z palet do palacyku.

Pliki: assets/sprites/buildings/{coop,storage,incubator}_l0..l9.svg
Plotno 480x440 jak dotad; ziemia (punkt wezla) na y = 404, srodek x = 240
(farm.tscn: offset (-240, -404)).

KURNIK: drzwi zawsze w tym samym miejscu (luk x 196..240, y 296..352),
bo farm.gd dorysowuje na nich ruchome skrzydlo (pochod kur, 13.4.0).

Styl jak reszta: gruby ciemny kontur, pastelowe kolory, bez filtrow SVG
(ThorVG ich nie obsluguje).

Uruchom: python3 tools/gen_levels.py
"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "sprites" / "buildings"
INK = "#6B4A2E"
BASE = 404


class Svg:
    def __init__(self, title: str):
        self.parts: list[str] = []
        self.defs: list[str] = []
        self.title = title
        self.n = 0

    def add(self, s: str) -> None:
        self.parts.append(s)

    def grad(self, c1: str, c2: str, vertical: bool = True) -> str:
        self.n += 1
        gid = f"g{self.n}"
        x2, y2 = ("0", "1") if vertical else ("1", "0")
        self.defs.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="{x2}" y2="{y2}">'
                         f'<stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/>'
                         f'</linearGradient>')
        return f"url(#{gid})"

    def text(self) -> str:
        return ("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"480\" height=\"440\" viewBox=\"0 0 480 440\">\n"
                f"  <!-- {self.title}. Generator: tools/gen_levels.py -->\n"
                "  <defs>" + "".join(self.defs) + "</defs>\n"
                f'  <g stroke="{INK}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round">\n'
                + "\n".join("    " + p for p in self.parts) + "\n  </g>\n</svg>\n")


def P(points) -> str:
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in points)


def poly(svg: Svg, points, fill, extra=""):
    svg.add(f'<polygon points="{P(points)}" fill="{fill}" {extra}/>')


def rect(svg: Svg, x, y, w, h, fill, extra=""):
    svg.add(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" fill="{fill}" {extra}/>')


def line(svg: Svg, x1, y1, x2, y2, color=INK, width=2.5, opacity=0.5):
    svg.add(f'<path d="M{x1:.1f} {y1:.1f}L{x2:.1f} {y2:.1f}" stroke="{color}" stroke-width="{width}" '
            f'stroke-opacity="{opacity}" fill="none"/>')


def shadow(svg: Svg, rx=200):
    svg.add(f'<ellipse cx="248" cy="{BASE}" rx="{rx}" ry="26" fill="#4F7D2D" fill-opacity="0.26" stroke="none"/>')


# ---------------------------------------------------------------- bryly

def box(svg: Svg, x, w, h, d, front, side, base=BASE):
    """Prostopadloscian w widoku 3/4: przod + bok (glebokosc d w prawo-gore)."""
    rect(svg, x, base - h, w, h, front)
    poly(svg, [(x + w, base - h), (x + w + d, base - h - d * 0.5), (x + w + d, base - d * 0.5),
               (x + w, base)], side)


def gable_roof(svg: Svg, x, w, h, d, peak, roof_l, roof_r, gable, base=BASE, over=14):
    """Dach dwuspadowy, szczyt od frontu."""
    top = base - h
    px = x + w / 2
    dx, dy = d, -d * 0.5
    poly(svg, [(x - over, top + 6), (px, top - peak), (px + dx, top - peak + dy),
               (x - over + dx, top + 6 + dy)], roof_l)
    poly(svg, [(px, top - peak), (x + w + over, top + 6), (x + w + over + dx, top + 6 + dy),
               (px + dx, top - peak + dy)], roof_r)
    poly(svg, [(x, top), (px, top - peak + 8), (x + w, top)], gable)


def flat_roof(svg: Svg, x, w, h, d, fill, base=BASE, lip=8):
    top = base - h
    poly(svg, [(x - lip, top), (x + w + lip, top), (x + w + lip + d, top - d * 0.5),
               (x - lip + d, top - d * 0.5)], fill)


def planks(svg: Svg, x, y, w, h, step=14, vertical=True, gaps=False):
    if vertical:
        i = x + step
        while i < x + w - 2:
            line(svg, i, y + 2, i, y + h - 2, width=2.5 if not gaps else 5, opacity=0.45 if not gaps else 0.8)
            i += step
    else:
        i = y + step
        while i < y + h - 2:
            line(svg, x + 2, i, x + w - 2, i, width=2.5, opacity=0.45)
            i += step


def bricks(svg: Svg, x, y, w, h, color="#B5523A"):
    rect(svg, x, y, w, h, color)
    row = 0
    yy = y + 12
    while yy < y + h:
        line(svg, x + 1, yy, x + w - 1, yy, color="#F3E3D0", width=2, opacity=0.8)
        off = 0 if row % 2 == 0 else 14
        xx = x + off + 28
        while xx < x + w:
            line(svg, xx, yy - 12, xx, yy, color="#F3E3D0", width=2, opacity=0.8)
            xx += 28
        yy += 12
        row += 1


def ribs(svg: Svg, x, y, w, h, step=10):
    i = x + step
    while i < x + w - 2:
        line(svg, i, y + 3, i, y + h - 2, color="#FFFFFF", width=3, opacity=0.35)
        line(svg, i + 3, y + 3, i + 3, y + h - 2, color=INK, width=1.5, opacity=0.35)
        i += step


def window(svg: Svg, x, y, w, h, glass="#BFE3F2", cross=True):
    rect(svg, x, y, w, h, glass)
    if cross:
        line(svg, x + w / 2, y, x + w / 2, y + h, width=3, opacity=0.7)
        line(svg, x, y + h / 2, x + w, y + h / 2, width=3, opacity=0.7)


def coop_door(svg: Svg, frame="#976236"):
    """Luk drzwi kurnika w STALYM miejscu (farm.gd rysuje na nim skrzydlo)."""
    svg.add(f'<path d="M186 352v-36a32 32 0 0 1 64 0v36Z" fill="{frame}"/>')
    svg.add('<path d="M196 352v-34a22 22 0 0 1 44 0v34Z" fill="#7E4F2A" stroke="none"/>')
    svg.add('<path d="M190 352h56l32 52H158Z" fill="#DAAF76"/>')
    for yy, x0, x1 in [(366, 182, 254), (380, 174, 262), (394, 166, 270)]:
        line(svg, x0, yy, x1, yy)


def silo(svg: Svg, x, w, h, body="#D9DDE2", cap="#B9C0C8", base=BASE):
    rect(svg, x, base - h, w, h, svg.grad(body, "#A9B1BA", vertical=False))
    poly(svg, [(x - 4, base - h), (x + w / 2, base - h - w * 0.45), (x + w + 4, base - h)], cap)
    for k in range(1, 4):
        line(svg, x + 2, base - h * k / 4, x + w - 2, base - h * k / 4, width=2, opacity=0.4)


def fan(svg: Svg, cx, cy, r=16):
    svg.add(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#CFD6DC"/>')
    for a in (0, 120, 240):
        svg.add(f'<path d="M{cx} {cy}l{r * 0.8:.1f} -4" stroke="{INK}" stroke-width="3" '
                f'transform="rotate({a} {cx} {cy})" fill="none"/>')


def mesh(svg: Svg, x, y, w, h):
    rect(svg, x, y, w, h, "#E8F2E0", 'fill-opacity="0.35"')
    i = x + 10
    while i < x + w:
        line(svg, i, y, i, y + h, width=1.5, opacity=0.6)
        i += 10
    i = y + 10
    while i < y + h:
        line(svg, x, i, x + w, i, width=1.5, opacity=0.6)
        i += 10


def flag(svg: Svg, x, y, color="#E4524A"):
    line(svg, x, y, x, y - 46, width=3.5, opacity=1)
    poly(svg, [(x, y - 46), (x + 30, y - 38), (x, y - 30)], color)


def column(svg: Svg, x, y, h, w=14):
    rect(svg, x, y, w, h, "#FBF6EC")
    rect(svg, x - 4, y - 6, w + 8, 8, "#F1E6D0")
    rect(svg, x - 4, y + h - 2, w + 8, 8, "#F1E6D0")


def dome(svg: Svg, cx, cy, rx, ry, fill):
    svg.add(f'<path d="M{cx - rx} {cy}A{rx} {ry} 0 0 1 {cx + rx} {cy}Z" fill="{fill}"/>')


def sign(svg: Svg, x, y, w, text, bg="#FFF3D6"):
    rect(svg, x, y, w, 24, bg, 'rx="5"')
    svg.add(f'<text x="{x + w / 2}" y="{y + 17}" font-family="sans-serif" font-size="14" '
            f'font-weight="bold" text-anchor="middle" fill="{INK}" stroke="none">{text}</text>')


def blocks(svg: Svg, xs, y):
    for x in xs:
        rect(svg, x, y, 26, 18, "#BDB5A6")


# ================================================================ KURNIK

def coop(level: int) -> str:
    s = Svg(f"Kurnik poziom {level + 1}")
    shadow(s, 150 + level * 7)
    if level == 0:  # budka z palet po dziadku
        box(s, 150, 160, 150, 50, s.grad("#D8B27A", "#B88A52"), "#A87A44")
        planks(s, 150, BASE - 150, 160, 150, step=16, gaps=True)
        poly(s, [(140, BASE - 150), (330, BASE - 166), (380, BASE - 192), (186, BASE - 178)],
             s.grad("#9FA7AE", "#7E868D"))  # krzywy kawalek blachy
        line(s, 170, BASE - 160, 320, BASE - 174, width=2, opacity=0.6)
        coop_door(s, "#A07040")
    elif level == 1:  # szopa kryta papa z dobudowka z desek
        box(s, 120, 200, 160, 56, s.grad("#E2BD86", "#C69A62"), "#B48450")
        planks(s, 120, BASE - 160, 200, 160)
        gable_roof(s, 120, 200, 160, 56, 70, "#3D3B3A", "#2C2A29", "#E9C894")
        for k in range(1, 4):
            line(s, 108 + k * 10, BASE - 160 - k * 12, 210, BASE - 222 + k * 0, color="#77736F", opacity=0.7)
        box(s, 60, 60, 100, 26, s.grad("#CFA46E", "#B08250"), "#9C7042")
        poly(s, [(52, BASE - 100), (120, BASE - 120), (120, BASE - 108), (52, BASE - 92)], "#3D3B3A")
        planks(s, 60, BASE - 100, 60, 100, step=15)
        coop_door(s)
    elif level == 2:  # stary kamper bez kol
        blocks(s, [120, 200, 300, 360], BASE - 18)
        s.add(f'<rect x="100" y="{BASE - 210}" width="300" height="192" rx="40" fill="{s.grad("#FBF6EA", "#E2DCCD")}"/>')
        rect(s, 100, BASE - 120, 300, 20, "#E89A5C", 'stroke="none"')
        rect(s, 100, BASE - 98, 300, 8, "#7FB0C9", 'stroke="none"')
        window(s, 270, BASE - 186, 90, 50)
        window(s, 120, BASE - 186, 50, 40)
        coop_door(s, "#B89A72")
    elif level == 3:  # ocieplony garaz blaszany
        box(s, 110, 240, 170, 60, s.grad("#B9C7D2", "#8C9DAB"), "#7D8D9A")
        ribs(s, 110, BASE - 170, 240, 170)
        gable_roof(s, 110, 240, 170, 60, 46, "#9AA8B4", "#7F8E9A", "#C3D0DA")
        window(s, 280, BASE - 140, 50, 36)
        coop_door(s, "#8C6A4A")
    elif level == 4:  # kurnik z plyty warstwowej
        box(s, 100, 260, 180, 64, s.grad("#E9EEE6", "#C9D3C4"), "#B5C0AF")
        planks(s, 100, BASE - 180, 260, 180, step=22, vertical=False)
        flat_roof(s, 100, 260, 180, 64, "#8FA493")
        window(s, 280, BASE - 150, 56, 34)
        window(s, 112, BASE - 150, 56, 34)
        coop_door(s, "#7C8A78")
    elif level == 5:  # murowany kurnik 5x7 ze szwagrem
        bricks(s, 96, BASE - 180, 270, 180)
        poly(s, [(366, BASE - 180), (426, BASE - 210), (426, BASE - 30), (366, BASE)], "#9A4430")
        gable_roof(s, 96, 270, 180, 60, 78, s.grad("#E06A50", "#C44E3A"), "#A83C2C", "#C45A44")
        rect(s, 300, BASE - 150, 50, 40, "#BFE3F2")
        line(s, 296, BASE - 106, 356, BASE - 110, width=4, opacity=0.9)  # krzywy parapet
        coop_door(s)
    elif level == 6:  # murowany 8x8 z wybiegiem
        rect(s, 70, BASE - 190, 320, 190, s.grad("#FBF4E6", "#E6D9C2"))
        bricks(s, 70, BASE - 60, 320, 60)
        poly(s, [(390, BASE - 190), (440, BASE - 215), (440, BASE - 25), (390, BASE)], "#D9C9AE")
        gable_roof(s, 70, 320, 190, 50, 84, s.grad("#E87A5E", "#CC5A44"), "#B04A38", "#F4E7D2")
        window(s, 92, BASE - 160, 60, 46)
        window(s, 300, BASE - 160, 60, 46)
        mesh(s, 30, BASE - 70, 40, 70)
        coop_door(s)
    elif level == 7:  # 10x10 z automatycznym karmieniem
        rect(s, 70, BASE - 200, 310, 200, s.grad("#F6F1E4", "#DCD3BF"))
        poly(s, [(380, BASE - 200), (430, BASE - 225), (430, BASE - 25), (380, BASE)], "#CFC4AD")
        gable_roof(s, 70, 310, 200, 50, 70, s.grad("#6E8FA8", "#577690"), "#48657C", "#EFE7D6")
        silo(s, 18, 46, 230, "#E9EDF0", "#AEB8C2")
        line(s, 64, BASE - 200, 110, BASE - 170, width=8, opacity=0.9)  # rura podajnika
        for x in (94, 150, 290, 330):
            window(s, x, BASE - 170, 36, 30)
        coop_door(s)
    elif level == 8:  # nowoczesny 12x12 z woliera i wentylacja
        rect(s, 60, BASE - 210, 330, 210, s.grad("#FFFFFF", "#E3E7EA"))
        poly(s, [(390, BASE - 210), (440, BASE - 235), (440, BASE - 25), (390, BASE)], "#C9D0D6")
        flat_roof(s, 60, 330, 210, 50, "#5D7E96")
        for x in (110, 190, 270, 350):
            fan(s, x, BASE - 240, 16)
        rect(s, 70, BASE - 180, 316, 22, "#7FB7D6", 'stroke="none"')
        mesh(s, 290, BASE - 120, 96, 120)
        mesh(s, 70, BASE - 120, 100, 120)
        coop_door(s, "#5D7E96")
    else:  # kurzy palacyk
        rect(s, 60, BASE - 200, 360, 200, s.grad("#FFFDF8", "#F1E6D3"))
        for x in (76, 132, 312, 372):
            column(s, x, BASE - 190, 180)
        gable_roof(s, 60, 360, 200, 30, 60, s.grad("#8FB4D9", "#6F94BA"), "#5C80A6", "#FFF8EA")
        dome(s, 240, BASE - 236, 56, 62, s.grad("#F5D46A", "#D9AE34"))
        flag(s, 240, BASE - 296)
        for x in (36, 420):
            rect(s, x, BASE - 250, 34, 250, s.grad("#FFFDF8", "#EADFCB"))
            poly(s, [(x - 6, BASE - 250), (x + 17, BASE - 300), (x + 40, BASE - 250)], "#6F94BA")
        window(s, 270, BASE - 170, 34, 50)
        window(s, 160, BASE - 170, 34, 50)
        sign(s, 170, BASE - 222, 140, "KURZY PAŁACYK", "#FFF1C2")
        coop_door(s, "#D9AE34")
    return s.text()


# ================================================================ MAGAZYN

def storage(level: int) -> str:
    s = Svg(f"Magazyn poziom {level + 1}")
    shadow(s, 140 + level * 8)
    if level == 0:  # lodowka w piwnicy
        poly(s, [(150, BASE - 30), (330, BASE - 30), (360, BASE), (120, BASE)], "#8D7A5E")  # klapa piwnicy
        line(s, 180, BASE - 22, 310, BASE - 22, width=3)
        s.add(f'<rect x="196" y="{BASE - 200}" width="96" height="190" rx="14" fill="{s.grad("#FFFFFF", "#DDE3E6")}"/>')
        line(s, 200, BASE - 130, 288, BASE - 130, width=3, opacity=0.8)
        rect(s, 274, BASE - 186, 8, 40, "#B9C0C8")
        rect(s, 274, BASE - 116, 8, 40, "#B9C0C8")
        svg_text = '<path d="M210 {y}l12 -10" stroke="#C9A35A" stroke-width="3"/>'.format(y=BASE - 60)
        s.add(svg_text)
    elif level == 1:  # zardzewialy Zuk bez kol
        blocks(s, [130, 320], BASE - 18)
        s.add(f'<path d="M110 {BASE - 18}V{BASE - 150}Q110 {BASE - 180} 140 {BASE - 180}H300l70 60V{BASE - 18}Z" '
              f'fill="{s.grad("#9DB79A", "#7A9478")}"/>')
        for cx, cy, r in [(170, BASE - 90, 18), (260, BASE - 60, 14), (330, BASE - 120, 12), (140, BASE - 150, 10)]:
            s.add(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#B5703A" stroke="none" fill-opacity="0.8"/>')
        window(s, 304, BASE - 166, 54, 40, cross=False)
        rect(s, 140, BASE - 160, 120, 40, "#D7E7EE")
        line(s, 200, BASE - 160, 200, BASE - 18, width=3)
    elif level == 2:  # garaz blaszany 3x5
        box(s, 130, 200, 150, 50, s.grad("#B9C7D2", "#8C9DAB"), "#7D8D9A")
        ribs(s, 130, BASE - 150, 200, 150)
        gable_roof(s, 130, 200, 150, 50, 36, "#9AA8B4", "#7F8E9A", "#C3D0DA")
        rect(s, 170, BASE - 110, 120, 110, "#A8B6C2")
        planks(s, 170, BASE - 110, 120, 110, step=14, vertical=False)
    elif level == 3:  # kontener z regalami
        box(s, 80, 300, 150, 50, s.grad("#E2734E", "#BE5634"), "#A8472A")
        ribs(s, 80, BASE - 150, 300, 150, step=14)
        poly(s, [(80, BASE - 150), (380, BASE - 150), (430, BASE - 175), (130, BASE - 175)], "#C85A38")
        rect(s, 300, BASE - 140, 70, 136, "#D06A46")
        line(s, 335, BASE - 140, 335, BASE - 4, width=3, opacity=0.8)
    elif level == 4:  # kontener-chlodnia i silos
        box(s, 60, 280, 150, 50, s.grad("#F4F7F9", "#D3DBE1"), "#BCC6CE")
        ribs(s, 60, BASE - 150, 280, 150, step=14)
        poly(s, [(60, BASE - 150), (340, BASE - 150), (390, BASE - 175), (110, BASE - 175)], "#C7D1D9")
        rect(s, 80, BASE - 130, 60, 50, "#9FB3C2")
        fan(s, 110, BASE - 105, 18)
        silo(s, 380, 60, 250)
    elif level == 5:  # magazyn z plyty + silos 10 t
        box(s, 50, 290, 180, 56, s.grad("#E9EEE6", "#C9D3C4"), "#B5C0AF")
        planks(s, 50, BASE - 180, 290, 180, step=22, vertical=False)
        flat_roof(s, 50, 290, 180, 56, "#8FA493")
        rect(s, 150, BASE - 130, 110, 130, "#A9B7A4")
        planks(s, 150, BASE - 130, 110, 130, step=13, vertical=False)
        silo(s, 390, 70, 280)
    elif level == 6:  # hala stalowa 12x15 z chlodnia
        box(s, 40, 320, 200, 56, s.grad("#C9D4DC", "#A2B0BC"), "#8E9DAA")
        ribs(s, 40, BASE - 200, 320, 200, step=12)
        gable_roof(s, 40, 320, 200, 56, 40, "#7F8E9A", "#6A7884", "#B9C6D0")
        rect(s, 140, BASE - 140, 120, 140, "#8A99A6")
        planks(s, 140, BASE - 140, 120, 140, step=14, vertical=False)
        rect(s, 60, BASE - 120, 50, 40, "#E8F4FA")
        fan(s, 85, BASE - 100, 16)
    elif level == 7:  # hala 20x20 z chlodnia i silosami
        box(s, 30, 300, 210, 50, s.grad("#D7E0E6", "#ADBAC4"), "#98A6B1")
        ribs(s, 30, BASE - 210, 300, 210, step=12)
        flat_roof(s, 30, 300, 210, 50, "#7F8E9A")
        rect(s, 120, BASE - 140, 120, 140, "#8A99A6")
        planks(s, 120, BASE - 140, 120, 140, step=14, vertical=False)
        silo(s, 370, 46, 290)
        silo(s, 420, 46, 260)
    elif level == 8:  # centrum logistyczne z sortownia
        box(s, 20, 360, 200, 50, s.grad("#FFFFFF", "#E1E6EA"), "#C5CDD3")
        flat_roof(s, 20, 360, 200, 50, "#6E8FA8")
        rect(s, 20, BASE - 170, 360, 24, "#F2B233", 'stroke="none"')
        for x in (40, 130, 220):
            rect(s, x, BASE - 110, 76, 110, "#9AAAB6")
            planks(s, x, BASE - 110, 76, 110, step=12, vertical=False)
        sign(s, 250, BASE - 140, 120, "SORTOWNIA JAJ")
        silo(s, 410, 50, 260)
    else:  # jajeczny palac
        rect(s, 30, BASE - 200, 380, 200, s.grad("#FFFDF8", "#F1E6D3"))
        for x in (50, 110, 300, 360):
            column(s, x, BASE - 190, 180)
        flat_roof(s, 30, 380, 200, 30, "#E9DCC3")
        s.add(f'<ellipse cx="220" cy="{BASE - 250}" rx="58" ry="74" fill="{s.grad("#FFF4CF", "#E9C76A")}"/>')
        flag(s, 220, BASE - 322, "#F2B233")
        for x in (414, 446):
            silo(s, x, 26, 300, "#F7E3A0", "#D9AE34")
        rect(s, 170, BASE - 120, 100, 120, "#D9AE34")
        sign(s, 150, BASE - 160, 140, "JAJECZNY PAŁAC", "#FFF1C2")
    return s.text()


# ================================================================ INKUBATOR

def incubator(level: int) -> str:
    s = Svg(f"Inkubator poziom {level + 1}")
    shadow(s, 110 + level * 10)

    def stand(x, w, h=60):
        rect(s, x, BASE - h, w, 10, "#B98A57")
        for lx in (x + 8, x + w - 18):
            rect(s, lx, BASE - h + 10, 10, h - 10, "#A07446")

    def unit(x, y, w, h, body, window_eggs=3, display=True):
        s.add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="12" fill="{s.grad(body, "#D9DFE3")}"/>')
        ww = w * 0.56
        rect(s, x + 12, y + 14, ww, h - 28, "#CFE9F3", 'rx="8"')
        for k in range(window_eggs):
            ex = x + 26 + k * (ww - 24) / max(1, window_eggs - 1) if window_eggs > 1 else x + 12 + ww / 2
            s.add(f'<ellipse cx="{ex:.1f}" cy="{y + h / 2 + 4:.1f}" rx="9" ry="12" fill="#FFF7E8"/>')
        if display:
            rect(s, x + w - 38, y + 18, 26, 16, "#2E3A40")
            s.add(f'<text x="{x + w - 25}" y="{y + 31}" font-family="sans-serif" font-size="11" '
                  f'text-anchor="middle" fill="#7CF29A" stroke="none">37.8</text>')

    if level == 0:  # pudlo ze styropianu z zarowka po babci
        stand(170, 140, 50)
        rect(s, 176, BASE - 140, 128, 90, "#FBFBF6")
        for k in range(5):
            s.add(f'<circle cx="{190 + k * 25}" cy="{BASE - 110 + (k % 2) * 20}" r="3" fill="#E4E4DC" stroke="none"/>')
        line(s, 240, BASE - 140, 260, BASE - 200, width=3, opacity=1)  # kabel
        s.add(f'<circle cx="262" cy="{BASE - 206}" r="14" fill="#FFF1A8"/>')
        sign(s, 186, BASE - 96, 108, "NIE RUSZAĆ!")
    elif level <= 4:  # coraz wieksze inkubatory na stoliku
        w = 140 + level * 30
        x = 240 - w / 2
        stand(x - 10, w + 20, 60)
        unit(x, BASE - 60 - (100 + level * 14), w, 100 + level * 14, "#FFFFFF", window_eggs=2 + level)
        if level >= 4:
            rect(s, x + w - 40, BASE - 60 - 20, 34, 18, "#4A5A62")  # akumulator 12 V
    elif level <= 7:  # szafy legowe
        n = level - 4  # 1..3 szafy
        w = 120
        x0 = 240 - (n * w + (n - 1) * 14) / 2
        for k in range(n):
            x = x0 + k * (w + 14)
            s.add(f'<rect x="{x}" y="{BASE - 260}" width="{w}" height="260" rx="10" fill="{s.grad("#FFFFFF", "#D3DADF")}"/>')
            for row in range(4):
                rect(s, x + 12, BASE - 240 + row * 56, w - 24, 44, "#CFE9F3", 'rx="6"')
                for e in range(3):
                    s.add(f'<ellipse cx="{x + 30 + e * 30}" cy="{BASE - 216 + row * 56}" rx="8" ry="11" fill="#FFF7E8"/>')
            rect(s, x + w - 34, BASE - 252, 24, 12, "#2E3A40")
        if level == 7:
            sign(s, x0, BASE - 290, 120, "GSM ALARM")
    else:  # wylegarnie (budynek)
        w = 300 if level == 8 else 330
        x = 230 - w / 2
        box(s, x, w, 200, 50, s.grad("#FFFFFF", "#E1E6EA"), "#C5CDD3")
        gable_roof(s, x, w, 200, 50, 54, "#E8A23A", "#C98420", "#FFF4DE")
        for k in range(3 if level == 8 else 4):
            window(s, x + 24 + k * 80, BASE - 160, 54, 40)
        rect(s, 210, BASE - 100, 60, 100, "#B9C6D0")
        sign(s, x + 30, BASE - 230 if level == 9 else BASE - 222, w - 60,
             "WYLĘGARNIA" if level == 8 else "PROFESJONALNA WYLĘGARNIA")
        # agregat pradotworczy
        rect(s, x + w + 6, BASE - 60, 60, 60, "#F2B233")
        planks(s, x + w + 6, BASE - 60, 60, 60, step=10, vertical=False)
    return s.text()


def main() -> None:
    for name, fn in (("coop", coop), ("storage", storage), ("incubator", incubator)):
        for level in range(10):
            (OUT / f"{name}_l{level}.svg").write_text(fn(level), encoding="utf-8")
    print("zapisano 30 rysunkow w", OUT)


if __name__ == "__main__":
    main()
