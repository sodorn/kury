#!/usr/bin/env python3
"""Rysuje plot - po jednej wersji na kazdy poziom rozbudowy (14.0: 10 poziomow).

Tomek: "Kolejne upgrade plotu i budynkow powinny ulepszac ich wyglad tez."
Poziom 0 (plot z pierwszego dnia) to plik fence_front.svg, rysowany recznie.
Poziomy 1-4 powstaja tutaj:

    1  mocny plot      - wyzsze slupki, trzecia poprzeczka
    2  sztachety       - gesty plot z zaostrzonymi sztachetami
    3  slupki z siatka - drewno plus stalowa siatka
    4  mur z siatka    - betonowe slupki, siatka i drut kolczasty

Kazdy poziom jest WYZSZY od poprzedniego. Plotno rosnie w gore, a dol
zostaje na miejscu - scena ustawia offset tekstury tak, zeby plot zawsze
stal na tej samej linii trawy (patrz _sync_fence w scenes/farm/farm.gd).

Uruchomienie:
    python3 tools/gen_fence.py && godot --headless --path . --import
"""

import pathlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "sprites" / "world"

## Przerwa na brame: miedzy tymi x nie ma przesla.
GATE_FROM, GATE_TO = 480, 600
WIDTH = 1080

DEFS = """<defs>
<linearGradient id="post" x1="0" y1="0" x2="0" y2="{h}" gradientUnits="userSpaceOnUse">
  <stop offset="0" stop-color="{p0}"/>
  <stop offset="1" stop-color="{p1}"/>
</linearGradient>
</defs>"""


def posts(top, bottom, step, width, first=42, pointed=False):
    """Slupki co `step` pikseli, z przerwa na brame."""
    out = []
    x = first
    while x < WIDTH - 40:
        if GATE_FROM < x < GATE_TO - 20:
            x += step
            continue
        if pointed:
            # Sztacheta zaostrzona U GORY: od lewego ramienia w szpic i w dol.
            half = width / 2.0
            out.append(
                '<path d="M%g %gL%g %gL%g %gV%gH%gZ" fill="url(#post)" stroke="{line}" stroke-width="{sw}"/>'
                % (x, top + 12, x + half, top, x + width, top + 12, bottom, x))
        else:
            out.append(
                '<rect x="%g" y="%g" width="%g" height="%g" rx="5" fill="url(#post)" stroke="{line}" stroke-width="{sw}"/>'
                % (x, top, width, bottom - top))
        x += step
    return out


def rails(ys, thick, top_of_gate):
    """Poziome poprzeczki, przerwane na bramie."""
    out = []
    for y in ys:
        for a, b in ((50, GATE_FROM), (GATE_TO, WIDTH - 50)):
            out.append(
                '<rect x="%g" y="%g" width="%g" height="%g" rx="4" fill="{rail}" stroke="{line}" stroke-width="2.5"/>'
                % (a, y, b - a, thick))
    out.append(
        '<rect x="%g" y="%g" width="22" height="%g" rx="6" fill="url(#post)" stroke="{line}" stroke-width="{sw}"/>'
        % (GATE_FROM - 2, top_of_gate, 0))
    out.pop()
    return out


def mesh(top, bottom, color, step=26):
    """Stalowa siatka: dwa zestawy ukosnych linii, przerwane na bramie."""
    out = ['<g stroke="%s" stroke-width="2.2" stroke-opacity="0.75" fill="none">' % color]
    span = bottom - top
    for a, b in ((50, GATE_FROM), (GATE_TO, WIDTH - 50)):
        x = a - span
        while x < b:
            x1, y1, x2, y2 = x, bottom, x + span, top
            if x1 < a:
                y1 = bottom - (a - x1)
                x1 = a
            if x2 > b:
                y2 = top + (x2 - b)
                x2 = b
            if x1 < x2:
                out.append('<path d="M%g %g %g %g"/>' % (x1, y1, x2, y2))
            x += step
        x = a
        while x < b + span:
            x1, y1, x2, y2 = x, bottom, x - span, top
            if x1 > b:
                y1 = bottom - (x1 - b)
                x1 = b
            if x2 < a:
                y2 = top + (a - x2)
                x2 = a
            if x2 < x1:
                out.append('<path d="M%g %g %g %g"/>' % (x1, y1, x2, y2))
            x += step
    out.append("</g>")
    return out


def build(name, height, line, sw, p0, p1, rail, body, opis):
    parts = [
        '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">'
        % (WIDTH, height, WIDTH, height),
        "<!-- WYGENEROWANE przez tools/gen_fence.py - nie edytuj recznie.",
        "     " + opis + " -->",
        DEFS.format(h=height, p0=p0, p1=p1),
    ]
    parts += body
    parts.append("</svg>")
    svg = "\n".join(parts).format(line=line, sw=sw, rail=rail)
    (OUT / (name + ".svg")).write_text(svg, encoding="utf-8")
    print("zapisano %s.svg (%dx%d)" % (name, WIDTH, height))


# 14.0 (wlasciciel 30.11): DZIESIEC poziomow plotu (0 = fence_front.svg ze
# startu, rysowany w tools/gen_ground.py). Kazdy wyzszy od poprzedniego.


def insulators(y, color="#F2C230"):
    """Zolte izolatory pastucha na slupkach + drut."""
    out = ['<g stroke="#5E5A52" stroke-width="2">']
    for a, b in ((50, GATE_FROM), (GATE_TO, WIDTH - 50)):
        out.append('<path d="M%d %g %d %g" stroke="#C9CDD2" stroke-width="2.4"/>' % (a, y, b, y))
    out.append("</g>")
    return out


def lamps(top):
    """Reflektory na wysokich slupach (Fort Kurczakowo)."""
    out = []
    for x in (70, 330, 760, 1010):
        out.append('<rect x="%d" y="%d" width="12" height="%d" rx="3" fill="#8F8A80" stroke="{line}" stroke-width="2.5"/>'
                   % (x - 6, top, 40))
        out.append('<path d="M%d %d h28 l-6 14 h-16 Z" fill="#4B4F55" stroke="{line}" stroke-width="2.5"/>'
                   % (x - 14, top - 6))
        out.append('<ellipse cx="%d" cy="%d" rx="9" ry="4" fill="#FFF3A8"/>' % (x, top + 8))
    return out


# 1 - plot z trzech desek: wyzsze slupki, trzy poprzeczki
H = 86
build("fence_front_1", H, "#7E4F2A", 3.4, "#FBEBCB", "#DCC79F", "#F2E4C4",
      rails([24, 44, 64], 11, 0) + posts(10, H - 6, 60, 16),
      "Poziom 2: plot z trzech desek i dobrych checi.")

# 2 - siatka na kury na kijach od szczotki: cienkie kije, rzadka siatka
H = 92
body = mesh(14, H - 8, "#A9B3BC", step=32)
body += rails([12], 6, 0)
body += posts(6, H - 6, 75, 10)
build("fence_front_2", H, "#7E4F2A", 3.0, "#F6E2BC", "#D7BC8C", "#E9D3A8", body,
      "Poziom 3: siatka na kury rozpieta na kijach od szczotki.")

# 3 - sztachety z rozbiorki stodoly (dawny poziom 2)
H = 98
body = rails([34, 62], 11, 0)
body += posts(16, H - 6, 30, 13, first=48, pointed=True)
body += posts(8, H - 6, 120, 20, first=42)
build("fence_front_3", H, "#7E4F2A", 3.4, "#FDF0D6", "#D9C098", "#E8D4AC", body,
      "Poziom 4: sztachety z rozbiorki stodoly wujka.")

# 4 - sztachety pomalowane na zielono jak u soltysa
H = 104
body = rails([36, 68], 11, 0)
body += posts(14, H - 6, 28, 14, first=46, pointed=True)
body += posts(6, H - 6, 112, 22, first=40)
build("fence_front_4", H, "#3F5A2C", 3.4, "#9CCB6A", "#6E9E44", "#86B65A", body,
      "Poziom 5: sztachety pomalowane na zielono jak u soltysa.")

# 5 - siatka lesna na debowych slupkach (dawny poziom 3)
H = 112
body = mesh(22, H - 10, "#9AA6B1")
body += rails([16, H - 22], 10, 0)
body += posts(8, H - 6, 90, 18)
build("fence_front_5", H, "#6E5240", 3.4, "#F4E3C2", "#CFB58A", "#D9BE91", body,
      "Poziom 6: siatka lesna na debowych slupkach.")

# 6 - siatka z pastuchem: jak 5 + dwa druty pastucha z izolatorami
H = 117
body = mesh(26, H - 10, "#9AA6B1")
body += rails([H - 22], 10, 0)
body += insulators(12) + insulators(30)
body += posts(8, H - 6, 90, 18)
body.append('<g fill="#F2C230" stroke="{line}" stroke-width="2">')
x = 42
while x < WIDTH - 40:
    if not (GATE_FROM < x < GATE_TO - 20):
        body.append('<rect x="%g" y="8" width="8" height="8" rx="2"/><rect x="%g" y="26" width="8" height="8" rx="2"/>'
                    % (x + 5, x + 5))
    x += 90
body.append("</g>")
build("fence_front_6", H, "#6E5240", 3.4, "#F4E3C2", "#CFB58A", "#D9BE91", body,
      "Poziom 7: siatka z pastuchem na akumulator od Malucha.")

# 7 - panele ogrodzeniowe na podmurowce
H = 122
body = []
for a, b in ((50, GATE_FROM), (GATE_TO, WIDTH - 50)):
    body.append('<rect x="%d" y="%d" width="%d" height="22" rx="4" fill="#C9C4B8" stroke="{line}" stroke-width="{sw}"/>'
                % (a, H - 28, b - a))
    body.append('<g stroke="#5D7A57" stroke-width="3">')
    xx = a + 10
    while xx < b - 4:
        body.append('<path d="M%g 18 V%d"/>' % (xx, H - 28))
        xx += 14
    body.append('<path d="M%d 22 H%d M%d %d H%d M%d %d H%d"/>' % (a, b, a, H // 2, b, a, H - 34, b))
    body.append("</g>")
body += posts(6, H - 6, 120, 16)
build("fence_front_7", H, "#3E4A3C", 3.4, "#7E9C76", "#5D7A57", "#C9C4B8", body,
      "Poziom 8: panele ogrodzeniowe na podmurowce, prosto z marketu.")

# 8 - mur z siatka i drutem kolczastym (dawny poziom 4)
H = 128
body = mesh(30, H - 22, "#B6C0C8", step=22)
body.append('<rect x="50" y="%d" width="%d" height="20" rx="5" fill="#C8C2B4" stroke="{line}" stroke-width="{sw}"/>'
            % (H - 26, GATE_FROM - 50))
body.append('<rect x="%d" y="%d" width="%d" height="20" rx="5" fill="#C8C2B4" stroke="{line}" stroke-width="{sw}"/>'
            % (GATE_TO, H - 26, WIDTH - 50 - GATE_TO))
body += rails([24], 9, 0)
body += posts(4, H - 6, 110, 24)
body.append('<g stroke="#8C98A2" stroke-width="2.4" fill="none">')
for a, b in ((50, GATE_FROM), (GATE_TO, WIDTH - 50)):
    body.append('<path d="M%d 12 %d 12"/>' % (a, b))
    x = a + 14
    while x < b:
        body.append('<path d="M%g 4 %g 20M%g 4 %g 20"/>' % (x - 6, x + 6, x + 6, x - 6))
        x += 28
body.append("</g>")
build("fence_front_8", H, "#5E5A52", 3.8, "#E7E3D8", "#B9B4A6", "#CFC9BA", body,
      "Poziom 9: mur z siatka i drutem kolczastym.")

# 9 - Fort Kurczakowo: ceglany mur, drut kolczasty, reflektory
H = 150
body = []
for a, b in ((50, GATE_FROM), (GATE_TO, WIDTH - 50)):
    body.append('<rect x="%d" y="44" width="%d" height="%d" rx="4" fill="#B8664A" stroke="{line}" stroke-width="{sw}"/>'
                % (a, b - a, H - 50))
    body.append('<g stroke="#8E4A35" stroke-width="2" fill="none">')
    row = 0
    yy = 44 + 16
    while yy < H - 8:
        body.append('<path d="M%d %d H%d"/>' % (a, yy, b))
        xx = a + (0 if row % 2 else 18)
        while xx < b:
            body.append('<path d="M%d %d V%d"/>' % (xx, yy - 16, yy))
            xx += 36
        yy += 16
        row += 1
    body.append("</g>")
    body.append('<rect x="%d" y="38" width="%d" height="10" rx="3" fill="#D8D2C4" stroke="{line}" stroke-width="2.5"/>'
                % (a - 4, b - a + 8))
body.append('<g stroke="#8C98A2" stroke-width="2.4" fill="none">')
for a, b in ((50, GATE_FROM), (GATE_TO, WIDTH - 50)):
    for y in (24, 34):
        body.append('<path d="M%d %d %d %d"/>' % (a, y, b, y))
    x = a + 14
    while x < b:
        body.append('<path d="M%g 18 %g 30M%g 18 %g 30"/>' % (x - 6, x + 6, x + 6, x - 6))
        x += 26
body.append("</g>")
body += lamps(2)
build("fence_front_9", H, "#5A3A2C", 3.8, "#E7E3D8", "#B9B4A6", "#CFC9BA", body,
      "Poziom 10: Fort Kurczakowo - mur, drut kolczasty i reflektory.")


# --- 13.0.2: boki wybiegu w stylu kazdego poziomu ---------------------------
# Wczesniej boki i tyl byly wypalone w ground.svg (zawsze drewniane) - po
# rozbudowie plotu zmienial sie tylko przod (zgloszenie wlasciciela 27.11).
# Tyl to teraz ta sama tekstura co przod (sprite FenceBack w farm.tscn),
# a boki - waskie pionowe paski z tego pliku: fence_side_0..9.svg (14.0).
SIDE_W = 48
SIDE_H = 730          # od y=850 do y=1580 w swiecie
SIDE_STYLE = [
    # (linia, slupek jasny, slupek ciemny, poprzeczka, krok slupkow, szer. slupka)
    ("#7E4F2A", "#FBEBCB", "#DCC79F", "#F2E4C4", 68, 16),   # 0 start
    ("#7E4F2A", "#FBEBCB", "#DCC79F", "#E9D6AE", 60, 18),   # 1 trzy deski
    ("#7E4F2A", "#F6E2BC", "#D7BC8C", "#E9D3A8", 75, 10),   # 2 kije + siatka
    ("#7E4F2A", "#FDF0D6", "#D9C098", "#E8D4AC", 30, 14),   # 3 sztachety
    ("#3F5A2C", "#9CCB6A", "#6E9E44", "#86B65A", 28, 14),   # 4 zielone sztachety
    ("#6E5240", "#F4E3C2", "#CFB58A", "#D9BE91", 90, 18),   # 5 siatka lesna
    ("#6E5240", "#F4E3C2", "#CFB58A", "#D9BE91", 90, 18),   # 6 + pastuch
    ("#3E4A3C", "#7E9C76", "#5D7A57", "#C9C4B8", 120, 16),  # 7 panele
    ("#5E5A52", "#E7E3D8", "#B9B4A6", "#CFC9BA", 110, 24),  # 8 mur + siatka
    ("#5A3A2C", "#D8D2C4", "#B8664A", "#B8664A", 100, 26),  # 9 fort
]
MESH_SIDES = (2, 5, 6, 7, 8)
WALL_SIDES = (8, 9)


def side(level):
    line, p0, p1, rail_color, step, pw = SIDE_STYLE[level]
    cx = SIDE_W / 2.0
    out = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">'
           % (SIDE_W, SIDE_H, SIDE_W, SIDE_H),
           "<!-- WYGENEROWANE przez tools/gen_fence.py - bok wybiegu, poziom %d -->" % level,
           '<defs><linearGradient id="post" x1="0" y1="0" x2="0" y2="60" gradientUnits="userSpaceOnUse">'
           '<stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>' % (p0, p1)]
    if level in MESH_SIDES:
        # pas siatki wzdluz boku
        out.append('<rect x="%g" y="20" width="14" height="%d" fill="none" stroke="%s" stroke-width="2"/>'
                   % (cx - 7, SIDE_H - 40, "#9AA6B1"))
        out.append('<g stroke="#9AA6B1" stroke-width="2" stroke-opacity="0.8">')
        y = 20
        while y < SIDE_H - 34:
            out.append('<path d="M%g %g %g %g M%g %g %g %g"/>' % (cx - 7, y, cx + 7, y + 14, cx + 7, y, cx - 7, y + 14))
            y += 14
        out.append("</g>")
    if level in WALL_SIDES:
        out.append('<rect x="%g" y="10" width="20" height="%d" rx="5" fill="%s" stroke="%s" stroke-width="3"/>'
                   % (cx - 10, SIDE_H - 20, "#B8664A" if level == 9 else "#C8C2B4", line))
        out.append('<path d="M%g 10 V%d" stroke="#8C98A2" stroke-width="2.4"/>' % (cx + 14, SIDE_H - 10))
    else:
        out.append('<rect x="%g" y="10" width="11" height="%d" rx="4" fill="%s" stroke="%s" stroke-width="2.5"/>'
                   % (cx - 5.5, SIDE_H - 20, rail_color, line))
    y = 68
    while y < SIDE_H - 10:
        tall = 60 if level else 52
        out.append('<rect x="%g" y="%g" width="%d" height="%d" rx="6" fill="url(#post)" stroke="%s" stroke-width="3.4"/>'
                   % (cx - pw / 2.0, y - tall, pw, tall, line))
        y += step
    out.append("</svg>")
    (OUT / ("fence_side_%d.svg" % level)).write_text("\n".join(out) + "\n", encoding="utf-8")
    print("zapisano fence_side_%d.svg" % level)


for _lv in range(len(SIDE_STYLE)):
    side(_lv)
