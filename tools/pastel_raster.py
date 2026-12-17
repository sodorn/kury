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


def outline_mask(rgba: np.ndarray, l: np.ndarray, s: np.ndarray) -> np.ndarray:
    """Waga 0..1: CIENKIE ciemne linie (kontur). Duze ciemne plamy (czarne
    piora Cemani, czubatki) nie sa konturem - zostaja czarne."""
    dark = ((l < DARK_FROM) & (s < 0.55)).astype(np.uint8)
    if rgba.shape[2] == 4:
        dark &= (rgba[..., 3] > 0).astype(np.uint8)
    size = max(rgba.shape[:2])
    k = max(5, int(round(size / 40.0)) | 1)          # ok. 2x grubosc konturu
    ker = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k))
    thick = cv2.morphologyEx(dark, cv2.MORPH_OPEN, ker)
    thick = cv2.dilate(thick, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3)))
    thin = (dark & (1 - thick)).astype(np.float32)
    thin = cv2.GaussianBlur(thin, (3, 3), 0)
    return thin * np.clip((DARK_FROM + 0.06 - l) / 0.14, 0.0, 1.0)


def soften(rgba: np.ndarray, outlines: bool = True) -> np.ndarray:
    if rgba.shape[2] == 3:
        rgba = np.dstack([rgba, np.full(rgba.shape[:2], 255, np.uint8)])
    rgb = np.ascontiguousarray(rgba[..., :3])
    hls = cv2.cvtColor(rgb, cv2.COLOR_RGB2HLS).astype(np.float32)
    h, l, s = hls[..., 0], hls[..., 1] / 255.0, hls[..., 2] / 255.0
    w = outline_mask(rgba, l, s) if outlines else np.zeros_like(l)
    l2 = l * (1 - w) + (0.20 + l * 0.75) * w
    s2 = s * (1 - w) + OUTLINE_SAT * w
    h2 = np.where(w > 0.5, OUTLINE_HUE, h)
    # Pastel.
    s2 = s2 * SAT_KEEP
    # Ciemne zostaja ciemne (czarne piora), jasniej robi sie tylko reszta.
    l2 = l2 + (0.90 - l2) * LIGHTEN * (1 - w) * np.clip(l / 0.45, 0.0, 1.0)
    out = np.stack([h2, np.clip(l2, 0, 1) * 255, np.clip(s2, 0, 1) * 255], axis=-1)
    rgb2 = cv2.cvtColor(out.astype(np.uint8), cv2.COLOR_HLS2RGB)
    res = rgba.copy()
    res[..., :3] = rgb2
    return res
