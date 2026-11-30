#!/usr/bin/env python3
"""Gemeinsame Tafel der Pflanzen (Fassung 4.4): textures/pflanzen_tafel.webp, 1024 × 1024, mit Durchsicht (Alpha).

Dattelpalme, Dumpalme, Tamariske, Akazie und Strauch nehmen ihre Rinde und ihr Laub aus dieser einen Tafel; so braucht
jede Pflanze im Spiel nur einen Zeichenaufruf (scripts/pflanzen.gd, Shader scripts/pflanzen.gdshader).
Gemalt wird mit Formeln, in doppelter Größe und dann verkleinert (glatte Kanten). Die Felder müssen zu FELD in
scripts/pflanzen.gd passen (Bildpunkte geteilt durch 1024).

Aufruf:  python3 tools/pflanzen_tafel.py [Zieldatei]     (braucht numpy und pillow)
"""
import math
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HIER = os.path.dirname(os.path.abspath(__file__))
ZIEL = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HIER, "..", "textures", "pflanzen_tafel.webp")
GR = 1024
S = 2                     # Übermalung: alles in doppelter Größe, am Ende verkleinert
rng = np.random.default_rng(23)

# Felder in Bildpunkten (x, y, Breite, Höhe)
FELDER = {
    "rinde_dattel": (0, 0, 128, 1024),
    "rinde_dum": (128, 0, 128, 1024),
    "rinde_ast": (256, 0, 128, 1024),
    "wedel": (384, 0, 256, 1024),
    "faecher": (640, 0, 256, 256),
    "tamariske": (640, 256, 256, 256),
    "akazie": (640, 512, 256, 256),
    "strauch": (640, 768, 256, 256),
    "datteln": (896, 0, 128, 128),
    "dumfrucht": (896, 128, 128, 128),
    "schilf": (896, 256, 128, 512),
}

bild = Image.new("RGBA", (GR * S, GR * S), (0, 0, 0, 0))


def feld(name):
    x, y, w, h = FELDER[name]
    return x * S, y * S, w * S, h * S


def rauschen(w, h, beta=2.0, seed=0):
    """weiches Rauschen (Werte 0..1), über die Frequenzen"""
    r = np.random.default_rng(seed)
    fx = np.fft.fftfreq(w)
    fy = np.fft.fftfreq(h)
    gx, gy = np.meshgrid(fx, fy)
    k = np.sqrt(gx ** 2 + gy ** 2)
    k[0, 0] = 1
    spek = (r.normal(size=(h, w)) + 1j * r.normal(size=(h, w))) / k ** (beta / 2)
    spek[0, 0] = 0
    a = np.real(np.fft.ifft2(spek))
    return (a - a.min()) / (a.max() - a.min())


def farbe(c, j=0.0):
    """Farbe (0..1) mit etwas Streuung der Helligkeit → Tupel 0..255"""
    f = 1.0 + rng.normal(0, j) * 2.0
    return tuple(int(max(0, min(255, v * f * 255))) for v in c) + (255,)


def einsetzen(name, arr):
    x, y, w, h = feld(name)
    bild.paste(Image.fromarray(arr.astype(np.uint8), "RGBA"), (x, y))


# ---------------------------------------------------------------- Rinde der Dattelpalme: die Stümpfe alter Wedel
def rinde_dattel():
    x0, y0, w, h = feld("rinde_dattel")
    im = Image.new("RGBA", (w, h), farbe((0.24, 0.19, 0.13)))
    d = ImageDraw.Draw(im)
    zeile = 30 * S
    n = 3
    bw = w / n
    for r in range(-1, h // zeile + 2):
        versatz = (r % 2) * 0.5
        for i in range(-1, n + 1):
            cx = (i + versatz) * bw
            cy = r * zeile
            # Raute: der abgeschnittene Blattstiel; oben die helle Schnittfläche, unten im Schatten
            j = lambda: rng.uniform(-0.12, 0.12)
            o = (cx + bw * j(), cy - zeile * (0.95 + j()))
            l = (cx - bw * (0.47 + j()), cy + zeile * j())
            rr = (cx + bw * (0.47 + j()), cy + zeile * j())
            u = (cx + bw * j(), cy + zeile * (0.95 + j()))
            m = (cx + bw * j(), cy + zeile * (0.12 + j()))
            hell = rng.uniform(0.85, 1.1)
            d.polygon([o, rr, m, l], fill=farbe((0.5 * hell, 0.41 * hell, 0.3 * hell), 0.02))
            d.polygon([l, m, rr, u], fill=farbe((0.4 * hell, 0.32 * hell, 0.23 * hell), 0.02))
            # Fasern hängen aus dem Spalt
            for f in range(5):
                fx = cx + rng.uniform(-bw * 0.35, bw * 0.35)
                d.line([(fx, cy + zeile * 0.05), (fx + rng.uniform(-2, 2) * S, cy + zeile * rng.uniform(0.35, 0.7))], fill=farbe((0.42, 0.33, 0.22), 0.03), width=S)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.2 * S))).astype(float)
    nn = rauschen(w, h, 1.2, 3)[..., None]
    a[..., :3] *= 0.8 + 0.35 * nn
    a[..., 3] = 255
    einsetzen("rinde_dattel", a)


# Dumpalme: glatt und grau, mit Ringnarben
def rinde_dum():
    x0, y0, w, h = feld("rinde_dum")
    n = rauschen(w, h, 2.2, 5)
    y = np.arange(h)[:, None] / S
    ring = np.abs(((y + 6 * n * 4) % 46) - 23) / 23.0
    hell = 0.3 + 0.1 * n - 0.12 * np.clip(1.0 - ring * 6, 0, 1)
    a = np.zeros((h, w, 4))
    a[..., 0] = hell * 1.1 * 255
    a[..., 1] = hell * 0.98 * 255
    a[..., 2] = hell * 0.82 * 255
    a[..., 3] = 255
    einsetzen("rinde_dum", a)


# Äste von Akazie und Tamariske: dunkel, längs gefurcht
def rinde_ast():
    x0, y0, w, h = feld("rinde_ast")
    nx = rauschen(w, h, 1.0, 8)
    furche = rauschen(w, h // 8, 1.6, 9)
    furche = np.repeat(furche, 8, axis=0)[:h]
    hell = 0.2 + 0.16 * nx + 0.12 * (furche > 0.55) - 0.08 * (furche < 0.3)
    a = np.zeros((h, w, 4))
    a[..., 0] = hell * 1.15 * 255
    a[..., 1] = hell * 1.0 * 255
    a[..., 2] = hell * 0.82 * 255
    a[..., 3] = 255
    einsetzen("rinde_ast", a)


# ---------------------------------------------------------------- Wedel der Dattelpalme
# Unten der Stiel (Bildunterkante), oben die Spitze. Die Mittelrippe läuft senkrecht durch die Mitte; die Fiedern
# stehen schräg zur Spitze hin, in der Mitte am längsten, am Stiel kurze Dornen.
def wedel():
    x0, y0, w, h = feld("wedel")
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    mx = w / 2
    schritt = 7 * S
    y = h - 30 * S
    while y > 10 * S:
        t = 1.0 - y / h               # 0 am Stiel, 1 an der Spitze
        for seite in (-1, 1):
            if t < 0.12:
                # Dornen am Stiel
                if rng.random() < 0.5:
                    l = rng.uniform(10, 22) * S
                    a = math.radians(rng.uniform(25, 45))
                    d.line([(mx, y), (mx + seite * math.sin(a) * l, y - math.cos(a) * l)], fill=farbe((0.55, 0.52, 0.34)), width=2 * S)
                continue
            laenge = (w / 2 - 4 * S) * math.sin(math.pi * min(1.0, (t - 0.1) / 0.92)) ** 0.6 * rng.uniform(0.82, 1.0)
            if rng.random() < 0.06:
                laenge *= 0.5            # abgebrochen
            a = math.radians(rng.uniform(52, 62) - t * 12)
            yy = y + rng.uniform(-2, 2) * S
            ex = mx + seite * math.sin(a) * laenge
            ey = yy - math.cos(a) * laenge
            breit = rng.uniform(4.5, 6.5) * S * (0.7 + 0.3 * math.sin(math.pi * t))
            # Fieder: schmal, lanzettlich, mit hellerer Mittellinie
            nx_, ny_ = (ey - yy), -(ex - mx)
            nl = math.hypot(nx_, ny_) or 1
            nx_, ny_ = nx_ / nl * breit / 2, ny_ / nl * breit / 2
            gruen = (0.44 + rng.normal(0, 0.03), 0.52 + rng.normal(0, 0.04), 0.27 + rng.normal(0, 0.03))
            mx2, my2 = (mx + ex) / 2, (yy + ey) / 2
            d.polygon([(mx, yy), (mx2 + nx_, my2 + ny_), (ex, ey), (mx2 - nx_, my2 - ny_)], fill=farbe(gruen))
            d.line([(mx, yy), (ex, ey)], fill=farbe((gruen[0] * 1.25, gruen[1] * 1.2, gruen[2] * 1.1)), width=max(1, S // 2))
        y -= schritt * rng.uniform(0.85, 1.15)
    # Mittelrippe
    for k in range(4):
        d.line([(mx, h), (mx, 6 * S)], fill=farbe((0.62, 0.6, 0.4)), width=int((7 - k * 1.5) * S))
    a = np.asarray(im).astype(float)
    hy = np.linspace(1.0, 0.0, h)[:, None]
    a[..., :3] *= (0.85 + 0.25 * hy)[..., None] if a.ndim == 3 else 1
    einsetzen("wedel", a)


# Fächerblatt der Dumpalme: Halbkreis aus gefalteten Strahlen, außen gespalten
def faecher():
    x0, y0, w, h = feld("faecher")
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = w / 2, h - 8 * S
    n = 26
    R = w / 2 - 4 * S
    for i in range(n):
        a0 = math.pi * (i / n)
        a1 = math.pi * ((i + 1) / n)
        am = (a0 + a1) / 2
        r1 = R * rng.uniform(0.86, 1.0)
        spalt = r1 * rng.uniform(0.66, 0.78)
        hell = 0.9 if i % 2 == 0 else 0.68
        c = farbe((0.46 * hell, 0.54 * hell, 0.26 * hell), 0.02)
        # innen geschlossen, außen zwei Spitzen
        p = [(cx, cy)]
        p.append((cx - math.cos(a0) * spalt, cy - math.sin(a0) * spalt))
        p.append((cx - math.cos(a0 + 0.02) * r1, cy - math.sin(a0 + 0.02) * r1))
        p.append((cx - math.cos(am) * spalt * 1.02, cy - math.sin(am) * spalt * 1.02))
        p.append((cx - math.cos(a1 - 0.02) * r1, cy - math.sin(a1 - 0.02) * r1))
        p.append((cx - math.cos(a1) * spalt, cy - math.sin(a1) * spalt))
        d.polygon(p, fill=c)
    d.ellipse([cx - 10 * S, cy - 10 * S, cx + 10 * S, cy + 10 * S], fill=farbe((0.5, 0.48, 0.3)))
    einsetzen("faecher", np.asarray(im).astype(float))


# Zweig der Tamariske: feine, hängende graugrüne Fäden, an manchen Spitzen rosa Blüten
def tamariske():
    x0, y0, w, h = feld("tamariske")
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k in range(70):
        sx = w / 2 + rng.normal(0, w * 0.14)
        sy = rng.uniform(0.05, 0.3) * h
        a = rng.uniform(-1.2, 1.2)
        l = rng.uniform(0.4, 0.7) * h
        pts = []
        x, y = sx, sy
        vx, vy = math.sin(a) * 2.0, -0.6
        for s in range(30):
            pts.append((x, y))
            vy += 0.22
            x += vx * S * 1.6
            y += vy * S * 1.6
            if y > h - 3 or x < 2 or x > w - 2:
                break
        c = farbe((0.46 + rng.normal(0, 0.04), 0.52 + rng.normal(0, 0.04), 0.38 + rng.normal(0, 0.03)))
        for p, q in zip(pts, pts[1:]):
            d.line([p, q], fill=c, width=2 * S)
            for f in (-1, 1):
                d.line([q, (q[0] + f * rng.uniform(2, 6) * S, q[1] + rng.uniform(2, 6) * S)], fill=c, width=S)
        if rng.random() < 0.18 and pts:
            ex, ey = pts[-1]
            d.ellipse([ex - 3 * S, ey - 5 * S, ex + 3 * S, ey + 5 * S], fill=farbe((0.82, 0.55, 0.62), 0.04))
    einsetzen("tamariske", np.asarray(im).astype(float))


# Laub der Akazie von oben: dichte, krause Fläche aus winzigen Fiederblättchen, gelbe Blütenkugeln, dazwischen Löcher
def akazie():
    x0, y0, w, h = feld("akazie")
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k in range(900):
        r = math.sqrt(rng.random()) * w * 0.47
        a = rng.uniform(0, math.tau)
        x = w / 2 + math.cos(a) * r
        y = h / 2 + math.sin(a) * r * 0.96
        b = rng.uniform(0, math.tau)
        l = rng.uniform(6, 12) * S
        c = farbe((0.25 + rng.normal(0, 0.03), 0.36 + rng.normal(0, 0.04), 0.16 + rng.normal(0, 0.02)))
        ex, ey = x + math.cos(b) * l, y + math.sin(b) * l
        d.line([(x, y), (ex, ey)], fill=farbe((0.3, 0.25, 0.15)), width=S)
        for j in range(5):
            t = (j + 1) / 6
            px, py = x + (ex - x) * t, y + (ey - y) * t
            for f in (-1, 1):
                qx, qy = px - math.sin(b) * f * 2.6 * S, py + math.cos(b) * f * 2.6 * S
                d.ellipse([qx - 1.6 * S, qy - 1.6 * S, qx + 1.6 * S, qy + 1.6 * S], fill=c)
    for k in range(26):
        r = math.sqrt(rng.random()) * w * 0.42
        a = rng.uniform(0, math.tau)
        x, y = w / 2 + math.cos(a) * r, h / 2 + math.sin(a) * r
        d.ellipse([x - 3.5 * S, y - 3.5 * S, x + 3.5 * S, y + 3.5 * S], fill=farbe((0.95, 0.8, 0.25), 0.03))
    einsetzen("akazie", np.asarray(im).astype(float))


# Wüstenstrauch: dürre Zweige vom Grund aus, kleine graugrüne Blätter, ein paar Dornen
def strauch():
    x0, y0, w, h = feld("strauch")
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    def zweig(x, y, a, l, dicke, tiefe):
        ex, ey = x + math.sin(a) * l, y - math.cos(a) * l
        d.line([(x, y), (ex, ey)], fill=farbe((0.36, 0.28, 0.2), 0.03), width=max(S, int(dicke)))
        for k in range(int(l / (5 * S))):
            t = rng.random()
            px, py = x + (ex - x) * t, y + (ey - y) * t
            c = farbe((0.48 + rng.normal(0, 0.04), 0.52 + rng.normal(0, 0.04), 0.36), 0.0)
            d.ellipse([px - 2.5 * S, py - 2 * S, px + 2.5 * S, py + 2 * S], fill=c)
        if tiefe > 0:
            for f in (-1, 1):
                zweig(ex, ey, a + f * rng.uniform(0.25, 0.6), l * rng.uniform(0.55, 0.75), dicke * 0.65, tiefe - 1)

    for k in range(7):
        zweig(w / 2 + rng.normal(0, 6 * S), h - 4 * S, rng.uniform(-1.1, 1.1), rng.uniform(0.3, 0.45) * h, 4 * S, 3)
    einsetzen("strauch", np.asarray(im).astype(float))


# Fruchtstände: Datteln (orange bis braun, an Rispen) und Früchte der Dumpalme (glänzend braun)
def datteln():
    x0, y0, w, h = feld("datteln")
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k in range(16):
        sx = w / 2 + rng.normal(0, 6) * S
        ex = sx + rng.normal(0, 18) * S
        ey = h * rng.uniform(0.6, 0.95)
        d.line([(w / 2, 2 * S), (ex, ey)], fill=farbe((0.75, 0.6, 0.25)), width=S)
        for j in range(5):
            t = rng.uniform(0.35, 1.0)
            px, py = w / 2 + (ex - w / 2) * t, 2 * S + (ey - 2 * S) * t
            c = farbe((0.78, 0.42, 0.12), 0.05) if rng.random() < 0.6 else farbe((0.5, 0.22, 0.08), 0.04)
            d.ellipse([px - 3.5 * S, py - 5 * S, px + 3.5 * S, py + 5 * S], fill=c)
    einsetzen("datteln", np.asarray(im).astype(float))

    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k in range(14):
        px = w / 2 + rng.normal(0, 14) * S
        py = h * rng.uniform(0.25, 0.85)
        d.line([(w / 2, 2 * S), (px, py)], fill=farbe((0.45, 0.35, 0.22)), width=S)
        d.ellipse([px - 7 * S, py - 8 * S, px + 7 * S, py + 8 * S], fill=farbe((0.42, 0.25, 0.12), 0.04))
        d.ellipse([px - 3 * S, py - 5 * S, px, py - 2 * S], fill=farbe((0.65, 0.45, 0.3)))
    einsetzen("dumfrucht", np.asarray(im).astype(float))


# Schilf und Binsen: hohe, schmale Halme mit Rispen
def schilf():
    x0, y0, w, h = feld("schilf")
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k in range(26):
        x = w / 2 + rng.normal(0, w * 0.13)
        top = h * rng.uniform(0.05, 0.35)
        neig = rng.normal(0, 10) * S
        c = farbe((0.4 + rng.normal(0, 0.04), 0.48 + rng.normal(0, 0.05), 0.24))
        d.line([(x, h), (x + neig, top)], fill=c, width=2 * S)
        if rng.random() < 0.5:
            d.ellipse([x + neig - 4 * S, top - 18 * S, x + neig + 4 * S, top + 4 * S], fill=farbe((0.6, 0.5, 0.34), 0.04))
        else:
            # Blatt, das sich zur Seite neigt
            f = rng.choice([-1, 1])
            d.line([(x + neig * 0.4, h * 0.6), (x + neig * 0.4 + f * 30 * S, h * 0.6 - 70 * S), (x + neig * 0.4 + f * 44 * S, h * 0.6 - 60 * S)], fill=c, width=2 * S)
    einsetzen("schilf", np.asarray(im).astype(float))


rinde_dattel()
rinde_dum()
rinde_ast()
wedel()
faecher()
tamariske()
akazie()
strauch()
datteln()
schilf()

aus = bild.resize((GR, GR), Image.LANCZOS)
# Ränder der Blätter nach außen ausbluten lassen: beim Verkleinern (Mipmaps) entsteht sonst ein dunkler Saum
a = np.asarray(aus).astype(float)
alpha = a[..., 3:4] / 255.0
farb = Image.fromarray(a[..., :3].astype(np.uint8))
for k in range(4):
    weich = np.asarray(farb.filter(ImageFilter.MaxFilter(3))).astype(float)
    leer = alpha[..., 0] < 0.5
    a[..., :3][leer] = weich[leer]
    farb = Image.fromarray(a[..., :3].astype(np.uint8))
Image.fromarray(a.astype(np.uint8), "RGBA").save(ZIEL, lossless=True)
print("Pflanzentafel:", os.path.normpath(ZIEL))
