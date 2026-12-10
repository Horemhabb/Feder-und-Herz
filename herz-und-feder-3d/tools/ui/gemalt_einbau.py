#!/usr/bin/env python3
"""Gemalte Rohbilder (ElevenCreative, siehe ELEVENLABS_BUDGET.md) für das Spiel aufbereiten.

Aufruf:  python3 tools/ui/gemalt_einbau.py <Ordner mit Rohbildern> [<Spielordner>]

Erwartet im Rohordner (was fehlt, wird übersprungen):
  basalt.png      nahtlose Kachel            -> ui/zier/gemalt/grund_dunkel.webp   (1024 x 1024)
  icons.png       Bogen 6 x 6, durchsichtig  -> ui/icons.webp                      (1020 x 1020, Feld 170)
  fassung.png     Kugelfassung, durchsichtig -> ui/zier/gemalt/kugel_fassung.webp  (576 x 576, Loch mittig)
  siegel.png      Tonsiegel, durchsichtig    -> ui/zier/gemalt/siegel.webp         (128 x 128)
  fluegelsonne.png Flügelsonne, durchsichtig -> ui/zier/gemalt/fluegelsonne.webp   (400 x 96)
  pforte.png, niederlage.png  16:9           -> ui/szenen/<name>.webp              (1280 x 720)

Das Werkzeug rechnet nur um (zuschneiden, mitteln, verkleinern, speichern); es erzeugt keine Bilder
und ruft keinen Dienst. Die Kugelfassung meldet am Ende, wie groß ihr Loch ist: diese Zahl gehört nach
scripts/kugel.gd (FASSUNG_LOCH_GEMALT).
"""
import os
import sys

import numpy as np
from PIL import Image

FELDER = 6
FELD = 170          # Bildpunkte je Feld im fertigen Bogen
RAND = 8            # Luft um jedes Symbol im Feld


def _luecke(belegt, mitte, weite):
    """Sucht nahe der erwarteten Gitterlinie die leerste Stelle (dort wird geschnitten)."""
    a = max(0, int(mitte - weite))
    b = min(len(belegt), int(mitte + weite))
    return a + int(np.argmin(belegt[a:b]))


def basalt(roh, ziel):
    a = np.asarray(Image.open(roh).convert("RGB")).astype(float)
    mittel = a.mean(axis=(0, 1))
    # ruhiger und dunkler, damit Schrift darauf steht: Zielton zwischen Basalt und hellem Basalt. Die Körnung wird
    # gedämpft (0.42; mit 0.55 flimmerten die hellen Pyritpunkte unter kleiner Schrift) und nach oben wie unten
    # weich begrenzt (26 Stufen), damit kein einzelner Punkt heller wird als matter Text.
    koernung = np.tanh((a - mittel) * 0.42 / 26.0) * 26.0
    b = np.clip(np.array([24.0, 27.0, 36.0]) + koernung, 0, 255).astype("uint8")
    Image.fromarray(b).resize((1024, 1024), Image.LANCZOS).save(ziel, "WEBP", quality=90, method=6)
    naht = max(np.abs(a[:, 0] - a[:, -1]).mean(), np.abs(a[0] - a[-1]).mean())
    innen = max(np.abs(a[:, 500] - a[:, 501]).mean(), np.abs(a[500] - a[501]).mean())
    print("grund_dunkel: Naht %.1f, innen %.1f (soll etwa gleich sein)" % (naht, innen))


def icons(roh, ziel):
    im = Image.open(roh).convert("RGBA")
    alpha = np.asarray(im)[..., 3]
    n = alpha.shape[0]
    z = n / FELDER
    # Zeilen: leerste Linie nahe jeder Gitterlinie; Spalten je Zeile ebenso
    zeilen = [0] + [_luecke((alpha > 40).sum(axis=1), i * z, z * 0.18) for i in range(1, FELDER)] + [n]
    bogen = Image.new("RGBA", (FELDER * FELD, FELDER * FELD), (0, 0, 0, 0))
    for r in range(FELDER):
        band = alpha[zeilen[r]:zeilen[r + 1]]
        spalten = [0] + [_luecke((band > 40).sum(axis=0), i * z, z * 0.18) for i in range(1, FELDER)] + [n]
        for c in range(FELDER):
            kasten = (spalten[c], zeilen[r], spalten[c + 1], zeilen[r + 1])
            feld = im.crop(kasten)
            fa = np.asarray(feld)[..., 3] > 24
            ys, xs = np.where(fa)
            stueck = feld.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
            # gleicher Maßstab für alle; nur was nicht ins Feld passt, wird weiter verkleinert
            m = min(FELD / z, (FELD - 2 * RAND) / max(stueck.size))
            gr = (max(1, round(stueck.width * m)), max(1, round(stueck.height * m)))
            stueck = stueck.resize(gr, Image.LANCZOS)
            bogen.alpha_composite(stueck, (c * FELD + (FELD - gr[0]) // 2, r * FELD + (FELD - gr[1]) // 2))
    bogen.save(ziel, "WEBP", quality=92, method=6)
    print("icons: %d x %d Felder zu je %d Bildpunkten" % (FELDER, FELDER, FELD))


def _kreis(alpha):
    """Mittelpunkt und Halbmesser des Lochs: von der Bildmitte in alle Richtungen bis zum ersten deckenden Punkt."""
    n = alpha.shape[0]
    cx = cy = n / 2.0
    for _ in range(4):
        px, py = [], []
        for w in np.linspace(0, 2 * np.pi, 720, endpoint=False):
            for r in range(4, n // 2):
                x = int(cx + r * np.cos(w))
                y = int(cy + r * np.sin(w))
                if not (0 <= x < n and 0 <= y < n):
                    break
                if alpha[y, x] > 128:
                    px.append(x)
                    py.append(y)
                    break
        px, py = np.array(px, float), np.array(py, float)
        # Ausgleichskreis (kleinste Quadrate)
        A = np.c_[2 * px, 2 * py, np.ones(len(px))]
        lo = np.linalg.lstsq(A, px ** 2 + py ** 2, rcond=None)[0]
        cx, cy = lo[0], lo[1]
        rad = np.sqrt(lo[2] + cx ** 2 + cy ** 2)
    return cx, cy, rad


def fassung(roh, ziel, seite=576):
    im = Image.open(roh).convert("RGBA")
    n = im.width
    cx, cy, rad = _kreis(np.asarray(im)[..., 3])
    # Loch in die Bildmitte rücken (die Fassung wird im Spiel um die Kugelmitte gezeichnet)
    dx, dy = int(round(n / 2 - cx)), int(round(n / 2 - cy))
    neu = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    neu.alpha_composite(im, (max(dx, 0), max(dy, 0)), (max(-dx, 0), max(-dy, 0)))
    # Reste im Loch tilgen (weicher Rand knapp innerhalb der Fassung)
    yy, xx = np.mgrid[0:n, 0:n]
    d = np.sqrt((xx - n / 2) ** 2 + (yy - n / 2) ** 2)
    a = np.asarray(neu).copy()
    a[..., 3] = (a[..., 3] * np.clip((d - (rad - 6)) / 3.0, 0, 1)).astype("uint8")
    Image.fromarray(a).resize((seite, seite), Image.LANCZOS).save(ziel, "WEBP", quality=94, method=6)
    print("kugel_fassung: Loch mittig, Halbmesser %.4f der halben Bildbreite (Verschiebung %d, %d)" % (rad / (n / 2), dx, dy))


def stueck(roh, ziel, breite, hoehe, rand=2):
    """Ein einzelnes durchsichtiges Motiv: auf den Inhalt zuschneiden, mittig in das Zielmaß setzen."""
    im = Image.open(roh).convert("RGBA")
    ys, xs = np.where(np.asarray(im)[..., 3] > 24)
    im = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    m = min((breite - 2 * rand) / im.width, (hoehe - 2 * rand) / im.height)
    gr = (max(1, round(im.width * m)), max(1, round(im.height * m)))
    aus = Image.new("RGBA", (breite, hoehe), (0, 0, 0, 0))
    aus.alpha_composite(im.resize(gr, Image.LANCZOS), ((breite - gr[0]) // 2, (hoehe - gr[1]) // 2))
    aus.save(ziel, "WEBP", quality=94, method=6)
    print("%s: %d x %d" % (os.path.basename(ziel), breite, hoehe))


def szene(roh, ziel):
    Image.open(roh).convert("RGB").resize((1280, 720), Image.LANCZOS).save(ziel, "WEBP", quality=86, method=6)
    print("%s: 1280 x 720" % os.path.basename(ziel))


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    roh = sys.argv[1]
    spiel = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "..", "..")
    plan = [
        ("basalt.png", "ui/zier/gemalt/grund_dunkel.webp", basalt),
        ("icons.png", "ui/icons.webp", icons),
        ("fassung.png", "ui/zier/gemalt/kugel_fassung.webp", fassung),
        ("siegel.png", "ui/zier/gemalt/siegel.webp", lambda a, b: stueck(a, b, 128, 128)),
        ("fluegelsonne.png", "ui/zier/gemalt/fluegelsonne.webp", lambda a, b: stueck(a, b, 400, 96)),
        ("pforte.png", "ui/szenen/pforte.webp", szene),
        ("niederlage.png", "ui/szenen/niederlage.webp", szene),
    ]
    for datei, ziel, tun in plan:
        quelle = os.path.join(roh, datei)
        if not os.path.exists(quelle):
            print("fehlt, übersprungen:", datei)
            continue
        pfad = os.path.join(spiel, ziel)
        os.makedirs(os.path.dirname(pfad), exist_ok=True)
        tun(quelle, pfad)


if __name__ == "__main__":
    main()
