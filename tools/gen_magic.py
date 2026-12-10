"""14.8.0 (SW1): stworzenia z tajemniczych jaj swiatecznych.

  magic_jednorozec.svg     - rozowy jednorozec z teczowym rogiem i grzywa,
  magic_smok_zielony.svg   - zielony smok,
  magic_smok_czerwony.svg  - czerwony smok,
  magic_smok_zloty.svg     - zloty smok.
Styl jak kury i psy: gruby ciemny kontur, gradienty, bez filtrow SVG.
Zwrocone w prawo. Uruchom: python3 -I tools/gen_magic.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIR = ROOT / "assets" / "sprites" / "animals"

UNICORN = """<svg xmlns="http://www.w3.org/2000/svg" width="230" height="200" viewBox="0 0 230 200">
  <!-- 14.8.0 (SW1): rozowy jednorozec z teczowym rogiem. Zwrocony w prawo. -->
  <defs>
    <radialGradient id="uBody" cx="100" cy="110" r="80" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#FFE3F1"/>
      <stop offset="0.65" stop-color="#FFB8DA"/>
      <stop offset="1" stop-color="#F28DBF"/>
    </radialGradient>
    <linearGradient id="uHorn" x1="0" y1="1" x2="0.4" y2="0">
      <stop offset="0" stop-color="#FF5D7A"/>
      <stop offset="0.2" stop-color="#FF9F43"/>
      <stop offset="0.4" stop-color="#FFE066"/>
      <stop offset="0.6" stop-color="#7BD88F"/>
      <stop offset="0.8" stop-color="#5BC0EB"/>
      <stop offset="1" stop-color="#C77DFF"/>
    </linearGradient>
  </defs>
  <g stroke="#7A3B5C" stroke-width="4" stroke-linejoin="round" stroke-linecap="round">
    <ellipse cx="110" cy="190" rx="80" ry="7" fill="#6B8F4E" fill-opacity="0.26" stroke="none"/>
    <!-- ogon teczowy -->
    <path d="M44 104Q14 96 10 130Q22 120 26 140Q34 124 40 146Q46 126 54 118Z" fill="#C77DFF"/>
    <path d="M44 106Q24 104 20 124Q32 116 36 132Q42 118 52 116Z" fill="#5BC0EB" stroke="none"/>
    <!-- nogi -->
    <path d="M66 138v42M86 142v38M134 142v38M154 138v42" stroke="#F28DBF" stroke-width="13"/>
    <path d="M60 180h14M80 180h14M128 180h14M148 180h14" stroke="#B35C8A" stroke-width="8"/>
    <!-- tulow -->
    <ellipse cx="110" cy="118" rx="64" ry="34" fill="url(#uBody)"/>
    <!-- szyja i glowa -->
    <path d="M150 112Q154 74 170 56L194 62Q186 92 176 122Z" fill="url(#uBody)"/>
    <ellipse cx="190" cy="62" rx="30" ry="22" fill="url(#uBody)" transform="rotate(18 190 62)"/>
    <ellipse cx="212" cy="74" rx="11" ry="9" fill="#FFD1E6"/>
    <circle cx="215" cy="72" r="2.5" fill="#7A3B5C" stroke="none"/>
    <!-- grzywa teczowa -->
    <path d="M168 42Q150 50 150 70Q142 86 152 104Q160 84 166 72Q172 58 180 48Z" fill="#FF5D7A"/>
    <path d="M176 40Q160 52 160 66Q156 80 162 92Q168 74 176 62Q182 52 186 44Z" fill="#FFE066"/>
    <path d="M184 40Q172 50 170 62Q170 72 172 80Q178 66 184 56Q190 48 192 44Z" fill="#5BC0EB"/>
    <!-- ucho -->
    <path d="M176 44L180 24l12 18Z" fill="#FFB8DA"/>
    <!-- rog -->
    <path d="M192 40L212 7L204 44Z" fill="url(#uHorn)"/>
    <path d="M196 34l12-4M199 24l10-4M202 14l8-3" fill="none" stroke-width="2"/>
    <!-- oko z rzesami -->
    <ellipse cx="194" cy="58" rx="5" ry="6" fill="#3B1E2E" stroke="none"/>
    <circle cx="196" cy="56" r="2" fill="#FFFFFF" stroke="none"/>
    <path d="M188 52l-5-4M192 50l-2-5M197 50l1-5" fill="none" stroke-width="2.5"/>
    <!-- rumieniec i gwiazdki na boku -->
    <circle cx="206" cy="66" r="5" fill="#FF8FB8" stroke="none" fill-opacity="0.8"/>
    <path d="M96 104l4 8l9 1l-7 6l2 9l-8-5l-8 5l2-9l-7-6l9-1Z" fill="#FFF3A8" stroke-width="2"/>
    <path d="M122 124l2 5l5 1l-4 3l1 5l-4-3l-4 3l1-5l-4-3l5-1Z" fill="#FFF3A8" stroke-width="1.5"/>
  </g>
</svg>
"""

DRAGON = """<svg xmlns="http://www.w3.org/2000/svg" width="230" height="200" viewBox="0 0 230 200">
  <!-- 14.8.0 (SW1): {name}. Zwrocony w prawo, skrzydla w gore. -->
  <defs>
    <radialGradient id="dBody{key}" cx="104" cy="112" r="80" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="{light}"/>
      <stop offset="0.6" stop-color="{mid}"/>
      <stop offset="1" stop-color="{dark}"/>
    </radialGradient>
  </defs>
  <g stroke="{line}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round">
    <ellipse cx="108" cy="190" rx="80" ry="7" fill="#6B8F4E" fill-opacity="0.26" stroke="none"/>
    <!-- skrzydlo dalsze -->
    <path d="M96 96Q70 40 40 26Q56 48 50 58Q66 60 64 74Q80 76 82 96Z" fill="{wing}" fill-opacity="0.9"/>
    <!-- ogon z kolcem -->
    <path d="M52 128Q22 138 14 112Q10 100 22 96Q20 112 34 116Q46 118 56 112Z" fill="url(#dBody{key})"/>
    <path d="M20 98L4 86l22 2Z" fill="{belly}"/>
    <!-- nogi -->
    <path d="M74 142v34M140 142v34" stroke="{dark}" stroke-width="16"/>
    <path d="M66 178l6-4l6 4l6-4M132 178l6-4l6 4l6-4" fill="none" stroke-width="3"/>
    <!-- tulow -->
    <ellipse cx="106" cy="122" rx="58" ry="36" fill="url(#dBody{key})"/>
    <path d="M70 140Q106 160 146 138Q140 120 106 124Q76 124 70 140Z" fill="{belly}"/>
    <path d="M80 134h50M78 144h56" fill="none" stroke-width="2" stroke-opacity="0.5"/>
    <!-- kolce na grzbiecie -->
    <path d="M64 96l6-14l8 10l6-16l8 12l8-14l6 14" fill="{belly}"/>
    <!-- szyja i glowa -->
    <path d="M142 112Q150 82 168 68L188 80Q176 100 164 124Z" fill="url(#dBody{key})"/>
    <ellipse cx="184" cy="70" rx="30" ry="24" fill="url(#dBody{key})"/>
    <path d="M196 74q22-2 24 10q-6 12-26 10Z" fill="url(#dBody{key})"/>
    <circle cx="212" cy="80" r="2.5" fill="{line}" stroke="none"/>
    <path d="M200 92q8 3 16 0" fill="none" stroke-width="2.5"/>
    <!-- rogi -->
    <path d="M168 50L160 26l16 20Z" fill="{horn}"/>
    <path d="M182 46L182 22l10 24Z" fill="{horn}"/>
    <!-- oko -->
    <ellipse cx="188" cy="64" rx="7" ry="8" fill="#FFFFFF"/>
    <ellipse cx="190" cy="65" rx="4" ry="5.5" fill="{eye}" stroke="none"/>
    <circle cx="191" cy="62" r="1.8" fill="#FFFFFF" stroke="none"/>
    <!-- skrzydlo blizsze -->
    <path d="M118 104Q118 50 150 22Q146 50 158 56Q148 64 160 76Q144 78 148 94Q132 92 130 108Z" fill="{wing}"/>
    <path d="M124 100Q130 66 150 30M136 100Q144 78 156 60" fill="none" stroke-width="2.5"/>
    <!-- iskierki z nosa -->
    <circle cx="224" cy="72" r="3" fill="#FFB020" stroke="none"/>
    <circle cx="228" cy="64" r="2" fill="#FFE066" stroke="none"/>
  </g>
</svg>
"""

DRAGONS = {
    "smok_zielony": {"name": "zielony smok", "light": "#B7EB8F", "mid": "#6CC24A", "dark": "#3F8A2C",
                     "line": "#2D5A1E", "belly": "#F3E9A6", "wing": "#8ED6A0", "horn": "#F3E9A6",
                     "eye": "#6B3A1E"},
    "smok_czerwony": {"name": "czerwony smok", "light": "#FFA08A", "mid": "#E5483A", "dark": "#A62A22",
                      "line": "#5E1A14", "belly": "#FFD08A", "wing": "#FF8466", "horn": "#FFE9B0",
                      "eye": "#3A1A10"},
    "smok_zloty": {"name": "zloty smok", "light": "#FFF1A6", "mid": "#F2C230", "dark": "#C08A10",
                   "line": "#7A5408", "belly": "#FFF8DC", "wing": "#FFD95E", "horn": "#FFFFFF",
                   "eye": "#5A3A08"},
}


def main() -> None:
    (DIR / "magic_jednorozec.svg").write_text(UNICORN, encoding="utf-8")
    for key, colors in DRAGONS.items():
        svg = DRAGON
        for k, v in colors.items():
            svg = svg.replace("{" + k + "}", v)
        svg = svg.replace("{key}", key)
        (DIR / f"magic_{key}.svg").write_text(svg, encoding="utf-8")
    print("zapisano 4 stworzenia w", DIR.relative_to(ROOT))


if __name__ == "__main__":
    main()
