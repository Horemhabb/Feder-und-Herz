class_name Sammlung
# Die Sammlung der Fundstücke (4.4, Befund B3). Uschebti, Herzskarabäus, Kanopenkrug, Papyrusrolle und die anderen
# Dinge aus leben.gd › FUNDE lagen bisher nur kurz im Bild und waren dann fort. Jetzt kommen sie in die Sammlung
# (Tasche, Abschnitt „Fundstücke“), mit ihrem Text. Was jemand mit ins Grab nahm, damit er nicht vergessen wird,
# erinnert jetzt dich: Jede Art gibt beim ersten Fund einmal eine kleine Gabe, die bleibt (Spiel.calc). Doppelte
# Stücke kaufen die Händler, der Hehler Pai zahlt das Doppelte (haendler.gd).
# Gespeichert wird nur, wie viele man von jeder Art hat: Spiel.funde {art: Zahl}; verkauft wird bis auf eines.

# Art → [Eigenschaft wie bei Ausrüstung (Daten.AFF), Wert, warum]
const GABEN := {
	"uschebti": ["find", 6, "Die Dienerfigur arbeitet für dich"],
	"skarabaeus": ["armor", 10, "Dein Herz sagt nicht gegen dich aus"],
	"kanope": ["loh", 1, "Der Leib bleibt vollständig"],
	"papyrus": ["xp", 6, "Der Weg durch die Duat wird nicht vergessen"],
	"anch": ["hp", 20, "Das Zeichen des Lebens"],
	"salbe": ["regen", 1, "Der Duft weckt Erinnerung"],
	"udjat": ["crit", 1, "Das heile Auge sieht für dich"],
	"spiegel": ["critDmg", 6, "Du erkennst dich darin, ein wenig"],
}
# Farbe des Stoffs (wie in der Welt: leben.gd › _fund_mesh)
const FARBE := {"uschebti": Color(0.24, 0.55, 0.78), "skarabaeus": Color(0.2, 0.56, 0.4), "kanope": Color(0.9, 0.86, 0.76),
	"papyrus": Color(0.88, 0.8, 0.58), "anch": Color(0.78, 0.55, 0.26), "salbe": Color(0.93, 0.9, 0.82), "udjat": Color(0.2, 0.38, 0.82),
	"spiegel": Color(0.86, 0.66, 0.34)}

static func def(art: String) -> Dictionary:
	for f in Leben.FUNDE:
		if f.art == art:
			return f
	return {}

static func zahl(art: String) -> int:
	return int(Spiel.funde.get(art, 0))

static func gefunden() -> int:
	return Leben.FUNDE.filter(func(f): return zahl(f.art) > 0).size()

# „+6 % Beuteglück“
static func gabe_txt(art: String) -> String:
	var g: Array = GABEN.get(art, [])
	if g.is_empty():
		return ""
	return "+%d%s %s" % [g[1], Daten.AFF[g[0]].unit, Daten.AFF[g[0]].name]

# Spiel.calc: die Gaben aller gefundenen Arten zu den Eigenschaften der Ausrüstung legen
static func gaben(a: Dictionary) -> void:
	for art in GABEN:
		if zahl(art) > 0:
			var g: Array = GABEN[art]
			a[g[0]] = a.get(g[0], 0) + g[1]

# aufgehoben (leben.gd › _aufheben): in die Sammlung legen. Rückgabe: true beim ersten Stück dieser Art
static func sammeln(art: String) -> bool:
	var erst := zahl(art) == 0
	Spiel.funde[art] = zahl(art) + 1
	Spiel.calc()
	Spiel.speichern()
	return erst

# Verkaufswert eines doppelten Stücks (der Hehler zahlt das Doppelte)
static func wert(hehler := false) -> int:
	return (20 + 8 * Stunden.hour_of(Spiel.fall)) * (2 if hehler else 1)

static func doppelte() -> Array:
	return Leben.FUNDE.filter(func(f): return zahl(f.art) > 1).map(func(f): return f.art)

static func verkaufen(art: String, hehler := false) -> int:
	if zahl(art) <= 1:
		return 0
	Spiel.funde[art] = zahl(art) - 1
	var w := wert(hehler)
	Spiel.shards += w
	Spiel.speichern()
	return w

# ---------------------------------------------------------------- Zeichen
# Jedes Stück als kleines Bild in seinem Stoff mit Goldrand, im Stil der Hieroglyphen (keine Bilddatei nötig)
static func _ell(m: Vector2, r: Vector2, n := 20, a0 := 0.0, a1 := TAU) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		var w := lerpf(a0, a1, float(i) / n)
		p.append(m + Vector2(cos(w) * r.x, sin(w) * r.y))
	return p

static func _form(c: CanvasItem, pts: PackedVector2Array, f: Color, rand: Color, w: float) -> void:
	c.draw_colored_polygon(pts, f)
	var z := pts.duplicate()
	z.append(pts[0])
	c.draw_polyline(z, rand, w, true)

static func zeichnen(c: CanvasItem, art: String, r: Rect2, da := true) -> void:
	var s := minf(r.size.x, r.size.y)
	var o := r.position + (r.size - Vector2(s, s)) / 2.0
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	var f: Color = FARBE.get(art, Zier.GOLD) if da else Color(0.22, 0.2, 0.18, 0.9)
	var g := Zier.GOLD if da else Color(0.42, 0.38, 0.32, 0.8)
	var dunkel := f.darkened(0.45)
	var w := maxf(1.5, s * 0.03)
	var poly := func(arr: Array) -> PackedVector2Array:
		var p := PackedVector2Array()
		for q in arr:
			p.append(P.call(q[0], q[1]))
		return p
	match art:
		"uschebti":
			# Mumienform: Perücke, Gesicht, gekreuzte Arme mit Hacken, Fußplatte
			_form(c, poly.call([[0.36, 0.3], [0.64, 0.3], [0.62, 0.55], [0.6, 0.86], [0.4, 0.86], [0.38, 0.55]]), f, g, w)
			_form(c, poly.call([[0.34, 0.14], [0.66, 0.14], [0.68, 0.36], [0.32, 0.36]]), dunkel, g, w)
			_form(c, _ell(P.call(0.5, 0.25), Vector2(0.1, 0.11) * s), f.lightened(0.15), g, w)
			c.draw_line(P.call(0.38, 0.46), P.call(0.62, 0.52), g, w)
			c.draw_line(P.call(0.62, 0.46), P.call(0.38, 0.52), g, w)
			_form(c, poly.call([[0.36, 0.86], [0.64, 0.86], [0.64, 0.92], [0.36, 0.92]]), dunkel, g, w)
		"skarabaeus":
			for sx in [-1.0, 1.0]:
				for i in 3:
					var y := 0.48 + i * 0.13
					c.draw_line(P.call(0.5 + sx * 0.18, y), P.call(0.5 + sx * 0.33, y + 0.05 - i * 0.06), g, w)
			_form(c, _ell(P.call(0.5, 0.6), Vector2(0.21, 0.26) * s), f, g, w)
			_form(c, _ell(P.call(0.5, 0.29), Vector2(0.13, 0.08) * s), dunkel, g, w)
			c.draw_line(P.call(0.5, 0.38), P.call(0.5, 0.84), g, w)
			c.draw_line(P.call(0.32, 0.46), P.call(0.68, 0.46), g, w)
		"kanope":
			_form(c, _ell(P.call(0.5, 0.62), Vector2(0.2, 0.26) * s), f, g, w)
			_form(c, poly.call([[0.34, 0.86], [0.66, 0.86], [0.62, 0.92], [0.38, 0.92]]), f.darkened(0.2), g, w)
			# Deckel: Kopf des Schakals mit zwei spitzen Ohren und Schnauze
			_form(c, poly.call([[0.38, 0.22], [0.42, 0.06], [0.47, 0.2], [0.53, 0.2], [0.58, 0.06], [0.62, 0.22], [0.66, 0.34], [0.8, 0.36], [0.62, 0.42], [0.36, 0.42]]), Color(0.18, 0.15, 0.13) if da else f, g, w)
			c.draw_circle(P.call(0.55, 0.3), s * 0.02, g)
		"papyrus":
			_form(c, poly.call([[0.16, 0.4], [0.84, 0.4], [0.84, 0.62], [0.16, 0.62]]), f, g, w)
			_form(c, _ell(P.call(0.16, 0.51), Vector2(0.05, 0.11) * s), f.darkened(0.15), g, w)
			_form(c, _ell(P.call(0.84, 0.51), Vector2(0.05, 0.11) * s), f.darkened(0.15), g, w)
			c.draw_line(P.call(0.5, 0.4), P.call(0.5, 0.62), Color(0.55, 0.2, 0.12) if da else g, w * 1.4)
			_form(c, _ell(P.call(0.5, 0.51), Vector2(0.08, 0.08) * s), Color(0.66, 0.16, 0.1) if da else dunkel, g, w)
		"anch":
			var ring := _ell(P.call(0.5, 0.27), Vector2(0.14, 0.17) * s, 24)
			c.draw_polyline(ring, g, w * 5.0, true)
			c.draw_polyline(ring, f, w * 2.6, true)
			_form(c, poly.call([[0.2, 0.44], [0.8, 0.44], [0.8, 0.54], [0.2, 0.54]]), f, g, w)
			_form(c, poly.call([[0.44, 0.54], [0.56, 0.54], [0.6, 0.92], [0.4, 0.92]]), f, g, w)
		"salbe":
			_form(c, _ell(P.call(0.5, 0.64), Vector2(0.27, 0.22) * s), f, g, w)
			_form(c, poly.call([[0.4, 0.3], [0.6, 0.3], [0.6, 0.44], [0.4, 0.44]]), f.darkened(0.12), g, w)
			_form(c, _ell(P.call(0.5, 0.28), Vector2(0.17, 0.05) * s), f.darkened(0.25), g, w)
			c.draw_line(P.call(0.28, 0.62), P.call(0.72, 0.62), g.darkened(0.2), w)
		"udjat":
			_form(c, poly.call([[0.12, 0.44], [0.3, 0.32], [0.55, 0.3], [0.8, 0.36], [0.9, 0.44], [0.7, 0.54], [0.4, 0.56], [0.2, 0.5]]), Color(0.92, 0.88, 0.8) if da else f, g, w)
			c.draw_circle(P.call(0.5, 0.43), s * 0.09, f)
			c.draw_arc(P.call(0.5, 0.43), s * 0.09, 0, TAU, 18, g, w)
			c.draw_polyline(poly.call([[0.12, 0.22], [0.4, 0.16], [0.7, 0.17], [0.9, 0.26]]), g, w * 2.2, true)
			c.draw_line(P.call(0.42, 0.56), P.call(0.36, 0.86), g, w * 2.0)
			c.draw_polyline(_ell(P.call(0.62, 0.74), Vector2(0.09, 0.09) * s, 14, -PI * 0.9, PI * 0.8), g, w * 2.0, true)
		"spiegel":
			# Spiegelscheibe über einem Griff in Gestalt einer Papyrusdolde
			_form(c, poly.call([[0.46, 0.56], [0.54, 0.56], [0.53, 0.86], [0.47, 0.86]]), dunkel, g, w)
			_form(c, poly.call([[0.4, 0.5], [0.6, 0.5], [0.52, 0.6], [0.48, 0.6]]), dunkel, g, w)
			_form(c, poly.call([[0.4, 0.86], [0.6, 0.86], [0.58, 0.92], [0.42, 0.92]]), dunkel, g, w)
			_form(c, _ell(P.call(0.5, 0.3), Vector2(0.23, 0.21) * s, 28), f, g, w)
			c.draw_arc(P.call(0.46, 0.27), s * 0.13, PI * 1.05, PI * 1.6, 10, Color(1, 1, 1, 0.45 if da else 0.1), w * 1.5)
		_:
			c.draw_circle(P.call(0.5, 0.5), s * 0.3, f)

# ---------------------------------------------------------------- Sammlung in der Tasche
# Eine Tafel mit allen Arten: Gefundenes mit Bild, Text, Gabe und Zahl; Fehlendes als dunkler Umriss
static func sammlung(hud: Hud) -> Control:
	var p := PanelContainer.new()
	Zier.tafel(p, "einlage", "", 16.0)   # in der Tasche: versenktes Feld ohne Gold
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(hud._para("Dinge, die jemand mit ins Grab nahm, damit er nicht vergessen wird. Wer sie aufhebt, erinnert sich für ihn: Jede Art schenkt dir beim ersten Fund eine kleine Gabe, die bleibt. Doppelte Stücke kaufen die Händler.", 13, Hud.DIM))
	var raster := GridContainer.new()
	raster.columns = 1 if hud.game.touch else 2
	raster.add_theme_constant_override("h_separation", 14)
	raster.add_theme_constant_override("v_separation", 8)
	for fd in Leben.FUNDE:
		raster.add_child(_karte(hud, fd))
	v.add_child(raster)
	return p

static func _karte(hud: Hud, fd: Dictionary) -> Control:
	var art: String = fd.art
	var da := zahl(art) > 0
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.custom_minimum_size = Vector2(0 if hud.game.touch else 400, 0)
	var bild := Control.new()
	bild.custom_minimum_size = Vector2(60, 60)
	bild.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bild.draw.connect(func():
		var r := Rect2(Vector2.ZERO, bild.size)
		Zier.platz_zeichnen(bild, r)
		zeichnen(bild, art, r.grow(-9), da)
		Zier.platz_zeichnen(bild, r, Color(Zier.GOLD, 0.8) if da else Color(0, 0, 0, 0), true))
	h.add_child(bild)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 1)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if da:
		var n := zahl(art)
		tv.add_child(hud._label(String(fd.name) + ("  ×%d" % n if n > 1 else ""), 16, Zier.GOLD_HELL))
		tv.add_child(hud._label("Gabe: %s" % gabe_txt(art), 13, Color("7ad08a")))
		tv.add_child(hud._para(String(fd.text), 13, Hud.PARCH))
		if n > 1:
			tv.add_child(hud._label("%d doppelt: Händler zahlen %d Scherben je Stück." % [n - 1, wert()], 12, Hud.DIM))
	else:
		tv.add_child(hud._label("%s · noch nicht gefunden" % fd.name, 15, Hud.DIM))
		tv.add_child(hud._label("Gabe: %s" % gabe_txt(art), 12, Color(0.55, 0.62, 0.5)))
	h.add_child(tv)
	return h
