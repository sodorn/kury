#!/usr/bin/env python3
"""GR2: wspolny styl grafik rastrowych (PNG/WEBP).

To samo, co tools/pastel_pass.py robi z SVG, tylko na pikselach:
  - ciemne, szare kontury (czarne z innych narzedzi) -> cieply ciemny braz,
  - delikatne „spastelowanie”: troche mniejsze nasycenie, troche jasniej.

Uzycie jako modul: soften(rgba_uint8_array) -> rgba_uint8_array.
"""
import numpy as np
import cv2

OUTLINE_HUE = 13      # braz (skala OpenCV 0-180)
OUTLINE_SAT = 0.42
DARK_FROM = 0.34      # ponizej tej jasnosci piksel liczy sie jako kontur
SAT_KEEP = 0.90
LIGHTEN = 0.14


def soften(rgba: np.ndarray) -> np.ndarray:
    rgb = rgba[..., :3]
    hls = cv2.cvtColor(rgb, cv2.COLOR_RGB2HLS).astype(np.float32)
    h, l, s = hls[..., 0], hls[..., 1] / 255.0, hls[..., 2] / 255.0
    # Kontur: im ciemniej i bardziej szaro, tym mocniej w braz.
    w = np.clip((DARK_FROM - l) / 0.14, 0.0, 1.0) * np.clip(1.15 - s, 0.0, 1.0)
    l2 = l * (1 - w) + (0.17 + l * 0.75) * w
    s2 = s * (1 - w) + OUTLINE_SAT * w
    h2 = np.where(w > 0.5, OUTLINE_HUE, h)
    # Pastel.
    s2 = s2 * SAT_KEEP
    l2 = l2 + (0.90 - l2) * LIGHTEN * (1 - w)
    out = np.stack([h2, np.clip(l2, 0, 1) * 255, np.clip(s2, 0, 1) * 255], axis=-1)
    rgb2 = cv2.cvtColor(out.astype(np.uint8), cv2.COLOR_HLS2RGB)
    res = rgba.copy()
    res[..., :3] = rgb2
    return res
