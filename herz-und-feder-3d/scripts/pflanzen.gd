class_name Pflanzen extends RefCounted
# Bäume und Sträucher der Duat (4.4): Dattelpalmen, Dumpalmen, Tamarisken, Akazien, Wüstensträucher.
# Vorher standen hier Kegel aus Glas und steife Palmen aus gestapelten Zylindern. Jetzt hat jede Pflanze einen
# gekrümmten Stamm mit Blattnarben und eine Krone aus gemalten Wedeln, Fächern oder Laubbüscheln (Tafel
# textures/pflanzen_tafel.webp aus tools/pflanzen_tafel.py), die sich im Wind wiegen (scripts/pflanzen.gdshader).
# Jede Pflanze ist ein Körper mit einem Stoff: ein Zeichenaufruf (und einer für den Schatten). Jede Art gibt es in
# einigen Spielarten, die einmal gebaut und geteilt werden; Drehung, Größe und Tönung macht jedes Exemplar eigen.

const TAFEL := "res://textures/pflanzen_tafel.webp"
# Felder der Tafel (wie FELDER in tools/pflanzen_tafel.py, geteilt durch 1024)
const FELD := {
	"rinde_dattel": Rect2(0, 0, 128, 1024), "rinde_dum": Rect2(128, 0, 128, 1024), "rinde_ast": Rect2(256, 0, 128, 1024),
	"wedel": Rect2(384, 0, 256, 1024), "faecher": Rect2(640, 0, 256, 256), "tamariske": Rect2(640, 256, 256, 256),
	"akazie": Rect2(640, 512, 256, 256), "strauch": Rect2(640, 768, 256, 256), "datteln": Rect2(896, 0, 128, 128),
	"dumfrucht": Rect2(896, 128, 128, 128), "schilf": Rect2(896, 256, 128, 512),
}
const SPIELARTEN := {"dattel": 6, "dum": 3, "tamariske": 3, "akazie": 3, "strauch": 4}

static var _stoff: ShaderMaterial
static var _netze := {}

static func stoff() -> ShaderMaterial:
	if _stoff:
		return _stoff
	_stoff = ShaderMaterial.new()
	_stoff.shader = load("res://scripts/pflanzen.gdshader")
	_stoff.set_shader_parameter("tafel", load(TAFEL))
	return _stoff

static func feld(name: String) -> Rect2:
	var r: Rect2 = FELD[name]
	# zwei Bildpunkte Rand, damit nichts vom Nachbarfeld hereinblutet
	return Rect2((r.position + Vector2(2, 2)) / 1024.0, (r.size - Vector2(4, 4)) / 1024.0)

static func _uv(f: Rect2, u: float, v: float) -> Vector2:
	return f.position + f.size * Vector2(u, v)

static func netz(art: String, v: int) -> ArrayMesh:
	var key := "%s_%d" % [art, v]
	if _netze.has(key):
		return _netze[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var g := Gestalt.new()
	match art:
		"dattel":
			_dattel(g, rng, v)
		"dum":
			_dum(g, rng)
		"tamariske":
			_tamariske(g, rng)
		"akazie":
			_akazie(g, rng)
		"strauch":
			_strauch(g, rng)
	var m := g.fertig(stoff())
	_netze[key] = m
	return m

# ein Exemplar in die Welt setzen
static func setzen(g: Node, art: String, pos: Vector3, rot: float, gross := 1.0, v := -1) -> MeshInstance3D:
	if v < 0:
		v = randi() % int(SPIELARTEN[art])
	var mi := MeshInstance3D.new()
	mi.mesh = netz(art, v)
	g.add_child(mi)
	mi.global_position = pos
	mi.rotation.y = rot
	mi.scale = Vector3.ONE * gross
	# jedes Exemplar etwas anders getönt: mal satter, mal staubiger
	var t := randf_range(-1.0, 1.0)
	mi.set_instance_shader_parameter("ton", Color(1.0 + t * 0.06, 1.0 + t * 0.02, 1.0 - t * 0.08) * randf_range(0.9, 1.08))
	return mi

# Palme an einem Platz der Karte (Oase, Allee): meist eine Dattelpalme, manchmal mit Schösslingen am Fuß,
# jede vierte eine Dumpalme mit gegabeltem Stamm
static func palme(g: Node, pos: Vector3, rot: float) -> Node3D:
	if randf() < 0.24:
		return setzen(g, "dum", pos, rot, randf_range(0.9, 1.1))
	var mi := setzen(g, "dattel", pos, rot, randf_range(0.85, 1.15))
	if randf() < 0.3:
		# ein junger Trieb neben der alten Palme
		var w := randf() * TAU
		setzen(g, "dattel", pos + Vector3(cos(w), 0, sin(w)) * 0.55, randf() * TAU, randf_range(0.35, 0.5))
	return mi

# Gehölz im offenen Land (dort, wo früher Glasnadeln standen): je nach Platz Strauch, Tamariske oder Akazie
static func gehoelz(g: Node, pos: Vector3, r: float) -> Node3D:
	var art := "strauch"
	var z := randf()
	if r > 1.15:
		art = "akazie" if z < 0.6 else "tamariske"
	elif r > 0.85:
		art = "tamariske" if z < 0.55 else ("akazie" if z < 0.8 else "strauch")
	var mi := setzen(g, art, pos, randf() * TAU, randf_range(0.85, 1.15) * (clampf(r / 0.9, 0.8, 1.3) if art == "strauch" else 1.0))
	if art == "strauch" and randf() < 0.5:
		var w := randf() * TAU
		setzen(g, "strauch", pos + Vector3(cos(w), 0, sin(w)) * r * 0.7, randf() * TAU, randf_range(0.5, 0.75))
	return mi

static func _farbe(biege: float, flattern: float, duerr: float, licht: float) -> Color:
	return Color(clampf(biege, 0.0, 1.0), clampf(flattern, 0.0, 1.0), clampf(duerr, 0.0, 1.0), clampf(licht, 0.0, 1.0))

# Stamm entlang eines Weges; Biegung wächst mit der Höhe
# baender: [Phase, Frequenz 1, Frequenz 2] für helle und dunkle Bänder entlang des Stamms (leer: gleichmäßig)
static func _stamm(g: Gestalt, weg: Array, r: Array, rinde: String, hoehe: float, seg := 9, biege_oben := 0.25, baender := []) -> void:
	g.atlas = feld(rinde)
	var l := 0.0
	for i in weg.size() - 1:
		l += (weg[i + 1] - weg[i]).length()
	g.atlas_laenge = maxf(l, 3.0)
	if baender.is_empty():
		g.biege = func(p: Vector3) -> Color: return _farbe(pow(clampf(p.y / hoehe, 0.0, 1.0), 1.6) * biege_oben, 0.0, 0.0, 0.85 + 0.15 * clampf(p.y / hoehe, 0.0, 1.0))
	else:
		g.biege = func(p: Vector3) -> Color:
			var band: float = 0.5 * sin(p.y * float(baender[1]) + float(baender[0])) + 0.5 * sin(p.y * float(baender[2]) + p.x * 4.0)
			return _farbe(pow(clampf(p.y / hoehe, 0.0, 1.0), 1.6) * biege_oben, 0.0, clampf(band - 0.55, 0.0, 0.4), (0.8 + 0.15 * clampf(p.y / hoehe, 0.0, 1.0)) * (0.88 + 0.12 * band))
	g.ringe(weg, r.map(func(x): return Vector2(x, x)), seg, false)
	g.biege = Callable()
	g.atlas = Rect2()

# gebogener Weg: von a mit Anfangsrichtung d, Länge l, Biegung nach unten (haengen), n Abschnitte
static func _bogen(a: Vector3, d: Vector3, l: float, haengen: float, n: int) -> Array:
	var weg := []
	for i in n + 1:
		var t := float(i) / n
		weg.append(a + d * l * t + Vector3(0, -1, 0) * l * haengen * t * t)
	return weg

# ---------------------------------------------------------------- Dattelpalme
static func _dattel(g: Gestalt, rng: RandomNumberGenerator, v: int) -> void:
	var hoehe := rng.randf_range(4.2, 6.6)
	# der Stamm neigt sich und richtet sich zur Krone hin wieder etwas auf
	var neig := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.04, 0.16)
	var weg := []
	var r := []
	var n := 9
	for i in n + 1:
		var t := float(i) / n
		weg.append(Vector3(0, hoehe * t, 0) + neig * hoehe * (t - 0.35 * t * t))
		r.append(lerpf(0.3, 0.2, sqrt(t)) + (0.06 if i == n else 0.0) + (0.08 * (1.0 - t * 4.0) if t < 0.25 else 0.0))
	# Rinde nicht wie gestanzt (Feinschliff 4.5): mehr Ringe, deren Dicke ungleich springt (Wülste alter Blattansätze),
	# und Bänder, die heller oder dunkler sind (der Stamm ist an manchen Stellen geschält, an anderen faserig)
	var weg2 := []
	var r2 := []
	for i in weg.size() - 1:
		for h in 2:
			var tt := h * 0.5
			weg2.append(weg[i].lerp(weg[i + 1], tt))
			r2.append(lerpf(r[i], r[i + 1], tt) * rng.randf_range(0.9, 1.1))
	weg2.append(weg[-1])
	r2.append(r[-1])
	var baender := [rng.randf_range(0.0, TAU), rng.randf_range(2.1, 3.7), rng.randf_range(5.3, 7.9)]
	_stamm(g, weg2, r2, "rinde_dattel", hoehe, 9, 0.22, baender)
	var krone: Vector3 = weg[-1]
	# Kronenkopf: die jungen Wedelansätze
	g.biege = func(p: Vector3) -> Color: return _farbe(0.24, 0.0, 0.2, 0.6)
	g.atlas = feld("rinde_dattel")
	g.atlas_laenge = 2.0
	g.ringe([krone - Vector3(0, 0.25, 0), krone + Vector3(0, 0.1, 0), krone + Vector3(0, 0.35, 0)], [Vector2(0.24, 0.24), Vector2(0.27, 0.27), Vector2(0.12, 0.12)], 8, false)
	g.atlas = Rect2()
	g.biege = Callable()
	var wf := feld("wedel")
	var zahl := rng.randi_range(18, 24)
	var duerr_rock := v % 3 == 2      # manche tragen einen Rock aus alten, braunen Wedeln
	for i in zahl:
		var t := float(i) / zahl
		var az := TAU * t * 2.618 + rng.randf_range(-0.2, 0.2)   # wie in der Natur: im goldenen Winkel versetzt
		var lage := fmod(t * 3.0, 1.0)       # 0 oben (jung, steil) … 1 unten (alt, hängend)
		var steig := lerpf(1.15, -0.15, lage) + rng.randf_range(-0.12, 0.12)
		var laenge := rng.randf_range(2.6, 3.3) * (0.75 if lage < 0.15 else 1.0)
		var haengen := lerpf(0.1, 0.42, lage) + rng.randf_range(-0.05, 0.05)
		var duerr := 0.0 if lage < 0.75 else rng.randf_range(0.0, 0.45)
		_wedel(g, wf, krone + Vector3(0, 0.15 - lage * 0.3, 0), az, steig, laenge, haengen, duerr, krone)
	if duerr_rock:
		for i in rng.randi_range(4, 7):
			var az := rng.randf() * TAU
			_wedel(g, wf, krone - Vector3(0, 0.25, 0), az, rng.randf_range(-1.3, -1.0), rng.randf_range(2.0, 2.6), 0.05, 1.0, krone)
	# Fruchtstände unter der Krone
	if v % 2 == 0:
		var df := feld("datteln")
		for i in rng.randi_range(2, 4):
			var az := rng.randf() * TAU
			var an := krone + Vector3(cos(az) * 0.3, -0.2, sin(az) * 0.3)
			_kreuzkarte(g, df, an, Vector3(cos(az) * 0.25, -0.75, sin(az) * 0.25), 0.55, _farbe(0.24, 0.1, 0.0, 0.7), _farbe(0.3, 0.2, 0.0, 0.75))

# ein Wedel: Mittelrippe als Bogen, die Fiedern als V-förmig aufgefaltetes Band (gemalt in der Tafel)
static func _wedel(g: Gestalt, wf: Rect2, an: Vector3, az: float, steig: float, laenge: float, haengen: float, duerr: float, krone: Vector3) -> void:
	var waag := Vector3(cos(az), 0, sin(az))
	var d := (waag * cos(steig) + Vector3.UP * sin(steig)).normalized()
	var n := 7
	var weg := _bogen(an, d, laenge, haengen, n)
	var seite := Vector3.UP.cross(waag).normalized()
	var falte := 0.38
	for i in n:
		var stuecke := []
		for k in [i, i + 1]:
			var t := float(k) / n
			var p: Vector3 = weg[k]
			var tang: Vector3 = (weg[mini(k + 1, n)] - weg[maxi(k - 1, 0)]).normalized()
			var oben := tang.cross(seite).normalized()
			if oben.y < 0.0:
				oben = -oben
			var breite := 0.62 * pow(sin(PI * clampf((t - 0.04) / 0.96, 0.0, 1.0)), 0.6) + 0.02
			var links := p + (seite * cos(falte) + oben * sin(falte)) * breite
			var rechts := p + (-seite * cos(falte) + oben * sin(falte)) * breite
			var nrm := (oben * 0.65 + (p - krone).normalized() * 0.35).normalized()
			var b := 0.24 + 0.76 * t
			var licht := 0.55 + 0.45 * t
			stuecke.append({"l": links, "m": p, "r": rechts, "v": 1.0 - t, "n": nrm, "c_m": _farbe(b, 0.0, duerr, licht), "c_r": _farbe(b, 0.5 * t, duerr, licht)})
		var a: Dictionary = stuecke[0]
		var e: Dictionary = stuecke[1]
		g.blatt([a.l, a.m, e.m, e.l], [_uv(wf, 0.0, a.v), _uv(wf, 0.5, a.v), _uv(wf, 0.5, e.v), _uv(wf, 0.0, e.v)], [a.c_r, a.c_m, e.c_m, e.c_r], [a.n, a.n, e.n, e.n])
		g.blatt([a.m, a.r, e.r, e.m], [_uv(wf, 0.5, a.v), _uv(wf, 1.0, a.v), _uv(wf, 1.0, e.v), _uv(wf, 0.5, e.v)], [a.c_m, a.c_r, e.c_r, e.c_m], [a.n, a.n, e.n, e.n])

# zwei gekreuzte, senkrecht hängende Karten (Fruchtstände): oben bei an, nach unten um ab
static func _kreuzkarte(g: Gestalt, f: Rect2, an: Vector3, ab: Vector3, breite: float, c_oben: Color, c_unten: Color) -> void:
	var quer := ab.cross(Vector3.FORWARD).normalized()
	if quer.length() < 0.1:
		quer = Vector3.RIGHT
	for q in [quer, ab.cross(quer).normalized()]:
		var h: Vector3 = q * breite * 0.5
		var nn: Vector3 = ab.cross(h).normalized()
		g.blatt([an - h, an + h, an + ab + h, an + ab - h], [_uv(f, 0, 0), _uv(f, 1, 0), _uv(f, 1, 1), _uv(f, 0, 1)], [c_oben, c_oben, c_unten, c_unten], [nn, nn, nn, nn])

# Karte: unten Mitte bei fuss, nach oben um hoch, Breite quer; Normale n
static func _karte(g: Gestalt, f: Rect2, fuss: Vector3, hoch: Vector3, quer: Vector3, c_unten: Color, c_oben: Color, n: Vector3) -> void:
	var h := quer * 0.5
	g.blatt([fuss - h, fuss + h, fuss + h + hoch, fuss - h + hoch], [_uv(f, 0, 1), _uv(f, 1, 1), _uv(f, 1, 0), _uv(f, 0, 0)], [c_unten, c_unten, c_oben, c_oben], [n, n, n, n])

# ---------------------------------------------------------------- Dumpalme
# Hyphaene thebaica, die Palme Oberägyptens: der Stamm gabelt sich, jeder Ast trägt eine Krone aus Fächerblättern
static func _dum(g: Gestalt, rng: RandomNumberGenerator) -> void:
	var gabel := Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(2.0, 2.8), rng.randf_range(-0.2, 0.2))
	var hoehe := 6.0
	_stamm(g, [Vector3.ZERO, gabel * 0.5, gabel], [0.28, 0.21, 0.2], "rinde_dum", hoehe, 8, 0.15)
	var w0 := rng.randf() * TAU
	var aeste := 2 if rng.randf() < 0.6 else 3
	for i in aeste:
		var w := w0 + TAU * i / aeste + rng.randf_range(-0.3, 0.3)
		var dir := (Vector3(cos(w), 0, sin(w)) * rng.randf_range(0.45, 0.7) + Vector3.UP).normalized()
		var l := rng.randf_range(1.6, 2.4)
		var ende := gabel + dir * l + Vector3(0, 0.1, 0)
		_stamm(g, [gabel, gabel + dir * l * 0.5, ende], [0.18, 0.16, 0.15], "rinde_dum", hoehe, 7, 0.3)
		_faecherkrone(g, rng, ende)

# Fächerkrone (Feinschliff 4.5): vorher lagen gleich große Fächer im goldenen Winkel flach um die Mitte, von oben ein
# Wagenrad. Jetzt drei Ebenen, wie bei der echten Dumpalme: oben junge, steil aufgerichtete Fächer, in der Mitte
# ausladende, unten alte, die herabhängen und vertrocknen. Jeder Fächer sitzt an einem eigenen Stiel, ist um seine
# Achse gekippt, unterschiedlich groß und an den Spitzen nach unten gebogen; die Richtungen streuen frei.
static func _faecherkrone(g: Gestalt, rng: RandomNumberGenerator, k: Vector3) -> void:
	var ff := feld("faecher")
	var rf := feld("rinde_dum")
	var zahl := rng.randi_range(16, 21)
	var az0 := rng.randf() * TAU
	for i in zahl:
		var ebene := rng.randf()
		var steig: float
		var stiel: float
		var r: float
		var duerr := 0.0
		if ebene < 0.3:          # oben: jung und steil
			steig = rng.randf_range(0.95, 1.4)
			stiel = rng.randf_range(0.2, 0.45)
			r = rng.randf_range(0.5, 0.7)
		elif ebene < 0.75:       # Mitte: ausladend
			steig = rng.randf_range(0.05, 0.7)
			stiel = rng.randf_range(0.45, 0.85)
			r = rng.randf_range(0.65, 0.92)
		else:                    # unten: alt, hängend, oft dürr
			steig = rng.randf_range(-1.15, -0.35)
			stiel = rng.randf_range(0.3, 0.6)
			r = rng.randf_range(0.55, 0.8)
			duerr = rng.randf_range(0.3, 1.0) if rng.randf() < 0.7 else 0.0
		# Richtungen frei gestreut, aber nicht alle auf einer Seite
		var az := az0 + TAU * float(i) / zahl + rng.randf_range(-0.9, 0.9)
		var waag := Vector3(cos(az), 0, sin(az))
		var d := (waag * cos(steig) + Vector3.UP * sin(steig)).normalized()
		var an := k + Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(-0.2, 0.15), rng.randf_range(-0.08, 0.08))
		var p := an + d * stiel - Vector3(0, stiel * stiel * 0.12, 0)
		# Blattstiel als schmales Band (Rinde)
		var quer := Vector3.UP.cross(waag).normalized()
		var cs := _farbe(0.3, 0.0, duerr, 0.7)
		var cs2 := _farbe(0.55, 0.0, duerr, 0.8)
		g.blatt([an - quer * 0.03, an + quer * 0.03, p + quer * 0.025, p - quer * 0.025], [_uv(rf, 0.3, 0.5), _uv(rf, 0.5, 0.5), _uv(rf, 0.5, 0.4), _uv(rf, 0.3, 0.4)], [cs, cs, cs2, cs2], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		# die Blattfläche knickt am Stielende nach unten ab und ist um ihre Achse gekippt
		var hin := (d + Vector3(0, -rng.randf_range(0.2, 0.55), 0)).normalized()
		var seite := hin.cross(Vector3.UP)
		if seite.length() < 0.1:
			seite = quer
		seite = seite.normalized().rotated(hin, rng.randf_range(-0.85, 0.85))
		var oben := seite.cross(hin).normalized()
		if oben.y < 0.0:
			oben = -oben
		var L := r * 1.7                                  # das gemalte Halbrund füllt nur die untere Hälfte des Feldes
		var haengen := rng.randf_range(0.12, 0.35) * L    # die Spitzen biegen sich nach unten
		var knick := oben * 0.2 * r
		var spitze := p + hin * L + knick - Vector3.UP * haengen
		var sl := p - seite * r + hin * L - Vector3.UP * haengen * 1.25
		var sr := p + seite * r + hin * L - Vector3.UP * haengen * 1.25
		var bl := p - seite * r - Vector3.UP * r * 0.18
		var br := p + seite * r - Vector3.UP * r * 0.18
		var licht := 0.62 if ebene >= 0.75 else (1.0 if ebene < 0.3 else 0.85)
		var c0 := _farbe(0.55, 0.15, duerr, licht * 0.75)
		var c1 := _farbe(0.85, 0.7, duerr, licht)
		var n1 := (oben + seite * 0.3).normalized()
		var n2 := (oben - seite * 0.3).normalized()
		g.blatt([bl, p, spitze, sl], [_uv(ff, 0.0, 1.0), _uv(ff, 0.5, 1.0), _uv(ff, 0.5, 0.0), _uv(ff, 0.0, 0.0)], [c0, c0, c1, c1], [n1, n1, n1, n1])
		g.blatt([p, br, sr, spitze], [_uv(ff, 0.5, 1.0), _uv(ff, 1.0, 1.0), _uv(ff, 1.0, 0.0), _uv(ff, 0.5, 0.0)], [c0, c0, c1, c1], [n2, n2, n2, n2])
	if rng.randf() < 0.7:
		var df := feld("dumfrucht")
		var az := rng.randf() * TAU
		_kreuzkarte(g, df, k + Vector3(cos(az) * 0.15, -0.1, sin(az) * 0.15), Vector3(0, -0.7, 0), 0.6, _farbe(0.3, 0.1, 0.0, 0.7), _farbe(0.35, 0.2, 0.0, 0.7))

# ---------------------------------------------------------------- Tamariske
# mehrere krumme Stämme, die Zweige hängen als graugrüne Schleier herab
static func _tamariske(g: Gestalt, rng: RandomNumberGenerator) -> void:
	var hoehe := rng.randf_range(2.8, 3.6)
	var spitzen := []
	for i in rng.randi_range(2, 3):
		var w := rng.randf() * TAU
		var aus := Vector3(cos(w), 0, sin(w))
		var a := aus * rng.randf_range(0.05, 0.2)
		var m := a + aus * rng.randf_range(0.3, 0.6) + Vector3(0, hoehe * 0.45, 0)
		var e := m + aus * rng.randf_range(0.4, 0.8) + Vector3(0, hoehe * 0.4, 0)
		_stamm(g, [a, a.lerp(m, 0.5) + Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.1, 0.1)), m, e], [0.13, 0.1, 0.08, 0.04], "rinde_ast", hoehe, 6, 0.35)
		spitzen.append(e)
		spitzen.append(m + aus.rotated(Vector3.UP, 1.2) * 0.6 + Vector3(0, 0.35, 0))
	var tf := feld("tamariske")
	for e in spitzen:
		for k in 3:
			var w := rng.randf() * TAU
			var at: Vector3 = e + Vector3(cos(w), rng.randf_range(-0.1, 0.4), sin(w)) * rng.randf_range(0.2, 0.7)
			var quer := Vector3(cos(w + PI / 2), 0, sin(w + PI / 2)) * rng.randf_range(1.2, 1.6)
			var hoch := Vector3(cos(w) * 0.25, -rng.randf_range(1.1, 1.5), sin(w) * 0.25)
			var n := (Vector3(cos(w), 0.4, sin(w))).normalized()
			# Karte hängt von oben (Bildoberkante am Zweig) nach unten
			_karte(g, tf, at + hoch, -hoch, quer, _farbe(0.9, 0.8, 0.0, 0.8), _farbe(0.55, 0.2, 0.0, 1.0), n)

# ---------------------------------------------------------------- Akazie
# Schirmakazie: kurzer Stamm, Äste schräg nach außen, oben eine flache, lichte Krone
static func _akazie(g: Gestalt, rng: RandomNumberGenerator) -> void:
	var hoehe := rng.randf_range(3.0, 3.8)
	var gabel := Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(1.0, 1.5), rng.randf_range(-0.2, 0.2))
	_stamm(g, [Vector3.ZERO, Vector3(0.05, gabel.y * 0.5, 0), gabel], [0.2, 0.16, 0.15], "rinde_ast", hoehe, 7, 0.1)
	var w0 := rng.randf() * TAU
	var aeste := rng.randi_range(3, 4)
	var enden := []
	for i in aeste:
		var w := w0 + TAU * i / aeste + rng.randf_range(-0.35, 0.35)
		var aus := Vector3(cos(w), 0, sin(w))
		var r := rng.randf_range(1.2, 1.9)
		var e := Vector3(0, hoehe + rng.randf_range(-0.25, 0.1), 0) + aus * r
		var m := gabel.lerp(e, 0.5) + aus * 0.15 - Vector3(0, 0.15, 0)
		_stamm(g, [gabel, m, e], [0.11, 0.08, 0.04], "rinde_ast", hoehe, 6, 0.3)
		enden.append(e)
	var af := feld("akazie")
	var kr := 2.2
	for lage in 2:
		var zahl := 7 if lage == 0 else 5
		for i in zahl:
			var w := rng.randf() * TAU
			var r := sqrt(rng.randf()) * kr * (1.0 if lage == 0 else 0.7)
			var c := Vector3(cos(w) * r, hoehe + 0.2 - lage * 0.3 + rng.randf_range(-0.1, 0.1), sin(w) * r)
			var gr := rng.randf_range(1.6, 2.3) * (1.0 if lage == 0 else 0.8)
			var kipp := Basis(Vector3(cos(w + PI / 2), 0, sin(w + PI / 2)), rng.randf_range(-0.25, 0.25) + r / kr * 0.25)
			var a := kipp * Vector3(gr * 0.5, 0, 0)
			var b := kipp * Vector3(0, 0, gr * 0.5)
			var nn := (kipp * Vector3.UP + Vector3(c.x, 0, c.z) * 0.15).normalized()
			var licht := 0.95 if lage == 0 else 0.6
			var col := _farbe(0.7 + 0.3 * r / kr, 0.6, 0.0, licht)
			g.blatt([c - a - b, c + a - b, c + a + b, c - a + b], [_uv(af, 0, 0), _uv(af, 1, 0), _uv(af, 1, 1), _uv(af, 0, 1)], [col, col, col, col], [nn, nn, nn, nn])
	# ein paar Laubbüschel senkrecht am Kronenrand, damit die Krone auch von der Seite Tiefe hat
	for e in enden:
		var w := atan2(e.z, e.x)
		var quer := Vector3(-sin(w), 0, cos(w)) * 1.4
		_karte(g, af, e - Vector3(0, 0.25, 0), Vector3(0, 0.7, 0), quer, _farbe(0.7, 0.3, 0.0, 0.6), _farbe(0.9, 0.6, 0.0, 0.9), Vector3(cos(w), 0.5, sin(w)).normalized())

# ---------------------------------------------------------------- Strauch
static func _strauch(g: Gestalt, rng: RandomNumberGenerator) -> void:
	var sf := feld("strauch")
	var zahl := 5
	for i in zahl:
		var w := PI * i / zahl + rng.randf_range(-0.2, 0.2)
		var quer := Vector3(cos(w), 0, sin(w)) * rng.randf_range(1.0, 1.4)
		var kipp := Vector3(-sin(w), 0, cos(w)) * rng.randf_range(-0.2, 0.2)
		var hoch := (Vector3.UP * rng.randf_range(0.8, 1.15) + kipp)
		var n := Vector3(-sin(w), 0.5, cos(w)).normalized()
		_karte(g, sf, Vector3(0, -0.04, 0), hoch, quer, _farbe(0.0, 0.0, 0.0, 0.55), _farbe(0.6, 0.6, 0.1, 1.0), n)
