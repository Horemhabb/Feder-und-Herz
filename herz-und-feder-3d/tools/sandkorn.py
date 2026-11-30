#!/usr/bin/env python3
"""Korn des Wüstensandes (Fassung 4.6.2): textures/sandkorn.png, 256 × 256, nahtlos.

Der Sand im Freiland (scripts/boden.gdshader, Weg „gelaende“) rechnet Rippel, Dünenlicht und Farbe selbst; aus dieser
kleinen Tafel kommt nur das Korn: feines Rieseln, einzelne dunkle Körner (Eisen, Basalt) und helle (Quarz), dazu ein
Hauch Fleckung. Kein Licht, keine Rippel, keine Perspektive: Die Tafel wird zweimal in verschiedener Größe und Drehung
gelesen und multipliziert, so wiederholt sich nichts sichtbar. Mittelwert 128 = Faktor 1,0 (der Shader rechnet × 2).

Nahtlos, weil alles im Frequenzraum gefiltert wird (das Rauschen ist dann von selbst periodisch).
Aufruf:  python3 tools/sandkorn.py [Zieldatei]     (braucht numpy und pillow)
"""
import os
import sys
import numpy as np
from PIL import Image

HIER = os.path.dirname(os.path.abspath(__file__))
ZIEL = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HIER, "..", "textures", "sandkorn.png")
GR = 256
rng = np.random.default_rng(1129)


def band(lo: float, hi: float) -> np.ndarray:
	"""periodisches Rauschen mit Wellenlängen zwischen lo und hi Bildpunkten, Mittel 0, Streuung 1"""
	f = np.fft.fftfreq(GR)
	fx, fy = np.meshgrid(f, f)
	r = np.sqrt(fx * fx + fy * fy)
	maske = ((r >= 1.0 / hi) & (r <= 1.0 / lo)).astype(float)
	# weiche Kanten im Frequenzraum: keine Ringe
	maske = np.clip(maske, 0, 1)
	w = np.fft.ifft2(np.fft.fft2(rng.standard_normal((GR, GR))) * maske).real
	return (w - w.mean()) / (w.std() + 1e-9)


def koerner(dichte: float, halbmesser: float) -> np.ndarray:
	"""einzelne runde Körner (0..1), nahtlos über den Rand"""
	n = int(GR * GR * dichte)
	out = np.zeros((GR, GR))
	ys, xs = np.mgrid[-3:4, -3:4]
	for _ in range(n):
		cx, cy = rng.integers(0, GR, 2)
		hm = halbmesser * rng.uniform(0.6, 1.4)
		stempel = np.clip(1.2 - np.sqrt(xs * xs + ys * ys) / hm, 0, 1)
		out[np.ix_((cy + ys[:, 0]) % GR, (cx + xs[0]) % GR)] = np.maximum(
			out[np.ix_((cy + ys[:, 0]) % GR, (cx + xs[0]) % GR)], stempel)
	return out


fein = band(1.5, 4.0)          # Rieseln
mittel = band(5.0, 24.0)       # Fleckung
dunkel = koerner(0.006, 1.1)
hell = koerner(0.004, 0.9)

l = 1.0 + 0.07 * fein + 0.045 * mittel - 0.32 * dunkel + 0.22 * hell
# dunkle Körner etwas rötlich, helle etwas kühl
r = l + 0.04 * dunkel - 0.02 * hell
g = l
b = l - 0.05 * dunkel + 0.03 * hell
bild = np.stack([r, g, b], axis=-1) * 0.5      # 1,0 → 128
bild = np.clip(bild * 255.0 + 0.5, 0, 255).astype(np.uint8)
Image.fromarray(bild, "RGB").save(ZIEL, optimize=True)
m = bild.reshape(-1, 3).mean(axis=0)
print("%s: %d × %d, Mittel %.1f %.1f %.1f" % (os.path.normpath(ZIEL), GR, GR, m[0], m[1], m[2]))
