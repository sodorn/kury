#!/usr/bin/env python3
"""15.2.0 (GR2, wlasciciel 17.12 zaakceptowal arkusze przed/po): jednorazowe
wyrownanie palety obrazkow rastrowych (tools/pastel_raster.py).
Portrety: tylko pastel (nie maja konturow). Reszta: brazowy kontur + pastel.
Oryginaly: historia git (commit przed 15.2.0)."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from pastel_raster import soften  # noqa: E402

files = sorted((ROOT / "assets/portraits").glob("*.webp")) + \
    sorted((ROOT / "assets/sprites/animals").glob("*.png")) + \
    sorted((ROOT / "assets/sprites/animals").glob("*.webp")) + \
    [ROOT / "assets/sprites/world/xmas_tree.webp"]
for f in files:
    im = Image.open(f)
    had_alpha = im.mode in ("RGBA", "LA") or "transparency" in im.info
    out = Image.fromarray(soften(np.array(im.convert("RGBA")), outlines="portraits" not in str(f)))
    if not had_alpha:
        out = out.convert("RGB")
    if f.suffix == ".webp":
        out.save(f, "WEBP", quality=92, method=6)
    else:
        out.save(f, "PNG")
    print(f.relative_to(ROOT))
