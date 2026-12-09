"""14.7.1 (E1c): trzy kundle z wlasnym wygladem, z rysunku kundla
(assets/sprites/animals/dog.svg i dog_leap.svg).

  dog_old.svg      - stary gluchy kundel: siwy, oba uszy klapniete, ogon
                     opuszczony, oczy przymkniete, wyblakla obroza;
  dog_small.svg    - maly tchorzliwy: chudszy, piaskowy, uszy po sobie,
                     ogon podkulony, duze wystraszone oko;
  dog_shaggy.svg   - duzy kudlaty agresor: ciemnobrazowy, kudly na grzbiecie,
                     zmarszczona brew, kly, obroza z cwiekami.
Do kazdego wersja _leap. Uruchom: python3 -I tools/gen_mutts.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIR = ROOT / "assets" / "sprites" / "animals"

TAIL = '<path d="M44 58Q22 40 30 22Q44 14 48 30Q50 44 56 56Z" fill="#A9815A"/>'
BODY = '<ellipse cx="104" cy="62" rx="62" ry="26" fill="url(#dgBody)"/>'
EAR_FLOP = '<path d="M152 30q-14-6-18 10q2 18 16 14Z" fill="#8A6442"/>'
EAR_UP = '<path d="M182 28L192 8l10 22Z" fill="#8A6442"/>'
EYE = ('<circle cx="176" cy="42" r="5" fill="#4A3324" stroke="none"/>\n'
       '    <circle cx="177.6" cy="40.4" r="1.8" fill="#FFFFFF" stroke="none"/>')
COLLAR = ('<path d="M146 58q8 12 20 14" fill="none" stroke="#C4552F" stroke-width="8"/>\n'
          '    <circle cx="156" cy="70" r="4.5" fill="#F2C14E" stroke="#6E5240" stroke-width="2"/>')
SPOT = '<path d="M80 48q16-8 26 4q-12 12-26 6Z" fill="#7C5A3C" stroke="none"/>'

VARIANTS = {
    "old": {
        "colors": {"#C9A276": "#CFCBC3", "#A9815A": "#A8A39A", "#8A6442": "#827D74",
                   "#D4AE84": "#DAD6CE", "#7C5A3C": "#6E6A63", "#EFE0CB": "#F6F4F0"},
        "parts": {
            TAIL: '<path d="M48 58Q30 66 26 86Q34 90 40 80Q46 70 56 64Z" fill="#A9815A"/>',
            EAR_UP: '<path d="M180 28q14-6 18 10q-2 18-16 14Z" fill="#8A6442"/>',
            EYE: ('<path d="M170 43q6 4 12 0" fill="none" stroke="#4A3324" stroke-width="3.5"/>\n'
                  '    <path d="M169 37q7-3 14 1" fill="none" stroke="#F6F4F0" stroke-width="3"/>'),
            COLLAR: COLLAR.replace("#C4552F", "#9C7A6A").replace("#F2C14E", "#C9B98C"),
        },
    },
    "small": {
        "colors": {"#C9A276": "#E6CB98", "#A9815A": "#CDA971", "#8A6442": "#A8864F",
                   "#D4AE84": "#EBD3A6", "#7C5A3C": "#B08A55", "#EFE0CB": "#FBF3E4"},
        "parts": {
            BODY: '<ellipse cx="106" cy="64" rx="56" ry="19" fill="url(#dgBody)"/>',
            TAIL: '<path d="M54 66Q40 78 58 94Q64 88 60 80Q60 74 64 70Z" fill="#A9815A"/>',
            EAR_FLOP: '<path d="M156 34q-18-4-24 6q8 8 22 4Z" fill="#8A6442"/>',
            EAR_UP: '<path d="M178 30q14-8 24-2q-8 8-22 6Z" fill="#8A6442"/>',
            EYE: ('<circle cx="176" cy="43" r="7" fill="#FFFFFF" stroke="#6E5240" stroke-width="2"/>\n'
                  '    <circle cx="177" cy="44" r="4.2" fill="#4A3324" stroke="none"/>\n'
                  '    <path d="M168 33q8-5 15 1" fill="none" stroke="#6E5240" stroke-width="2.5"/>'),
            COLLAR: COLLAR.replace("#C4552F", "#3E7CB1"),
        },
    },
    "shaggy": {
        "colors": {"#C9A276": "#7E5D41", "#A9815A": "#5E432E", "#8A6442": "#46301F",
                   "#D4AE84": "#8C6B4D", "#7C5A3C": "#2E1F14", "#EFE0CB": "#BFA383"},
        "parts": {
            SPOT: ('<path d="M46 60l6-14l7 9l6-15l8 12l7-15l8 12l8-15l7 12l8-14l7 12l8-13l7 12'
                   'l7-12l6 14Q104 50 46 60Z" fill="#46301F"/>\n'
                   '    <path d="M60 84l-4 8M78 88l-2 8M118 88l2 8M140 86l4 8" fill="none" '
                   'stroke="#46301F" stroke-width="5"/>'),
            EAR_FLOP: '<path d="M150 34L140 10l20 16Z" fill="#8A6442"/>',
            EYE: ('<circle cx="176" cy="43" r="4.5" fill="#E0A030" stroke="none"/>\n'
                  '    <circle cx="176" cy="43" r="2" fill="#1A120C" stroke="none"/>\n'
                  '    <path d="M166 34l18 7" fill="none" stroke="#1A120C" stroke-width="5"/>\n'
                  '    <path d="M184 66l3 6l3-6l3 6l3-6" fill="#FFFFFF" stroke="#1A120C" stroke-width="1.5"/>'),
            COLLAR: (COLLAR.replace("#C4552F", "#2B2B2B").replace("#F2C14E", "#BFC5CC")
                     + '\n    <path d="M148 60l-4-6M154 66l-5-4M161 70l-3-7" fill="none" '
                       'stroke="#BFC5CC" stroke-width="3"/>'),
        },
    },
}


def build(src: str, spec: dict) -> str:
    out = src
    for old, new in spec["parts"].items():
        assert old in out, old[:40]
        out = out.replace(old, new)
    for old, new in spec["colors"].items():
        out = out.replace(old, new)
    return out


def main() -> None:
    for frame in ["dog", "dog_leap"]:
        src = (DIR / f"{frame}.svg").read_text(encoding="utf-8")
        for name, spec in VARIANTS.items():
            suffix = "_leap" if frame == "dog_leap" else ""
            path = DIR / f"dog_{name}{suffix}.svg"
            path.write_text(build(src, spec), encoding="utf-8")
            print("zapisano", path.relative_to(ROOT))


if __name__ == "__main__":
    main()
