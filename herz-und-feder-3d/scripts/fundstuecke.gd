class_name Fundstuecke extends RefCounted
# Die Dinge aus den Bitten der Leute (4.4): Kamm, Schöpfkelle, Udjat-Amulett, Binsenpinsel, Sistrum, Samenbeutel, Anch.
# Vorher waren alle dasselbe kleine Kreuz. Jetzt hat jedes seine Gestalt, so wie man sie aus Gräbern kennt, liegt flach
# im Sand und ist etwas größer als in Natur, damit man es aus der Höhe erkennt. Dazu das Zeichen im Questbuch.

const ARTEN := ["kamm", "kelle", "udjat", "pinsel", "sistrum", "samen", "anch"]

# Zeichen im Questbuch (hud.gd › _quest_bild, Kennung „bitte_<art>“), im Stil der übrigen: Strich, 32er Raster
const ZEICHEN := {
	"bitte_kelle": '<circle cx="10" cy="21" r="7" §/><path d="M15.5 16L26 5.5c1.6-1.6 3.6.2 2.2 1.8" §/>',
	"bitte_kamm": '<path d="M5 15h22v4H5z" §/><path d="M7.5 19v8M11 19v8M14.5 19v8M18 19v8M21.5 19v8M25 19v8" §/><path d="M10 15c0-3 2-5 5-5h5l3-5M20 10v5" §/>',
	"bitte_udjat": '<path d="M4 14c4-6 20-6 24 0-4 5-20 5-24 0z" §/><circle cx="16" cy="13.5" r="2.8" §/><path d="M5 7.5c6-3 16-3 22 0M13 18.5l-2 9M19 18.5c2 4 7 3 7 7-1 2-3 1-3 0" §/>',
	"bitte_pinsel": '<rect x="4" y="9" width="24" height="9" rx="1.5" §/><circle cx="9" cy="13.5" r="1.8" §/><circle cx="14.5" cy="13.5" r="1.8" §/><path d="M5 25l22-3" §/>',
	"bitte_sistrum": '<path d="M16 30V18M12 18h8M11.5 18c-3.5-5-3.5-14 4.5-14s8 9 4.5 14M10 9.5h12M9.6 13.5h12.8" §/>',
	"bitte_samen": '<path d="M10.5 13c-6 4-5 14 5.5 14s11.5-10 5.5-14z" §/><path d="M11 13l-2-6h14l-2 6M10.5 13h11" §/>',
	"bitte_anch": '<ellipse cx="16" cy="8.5" rx="4.5" ry="5.5" §/><path d="M16 14v15M8 15.5h16" §/>',
}

static func stoff(name: String, col: Color, rauh: float, metall := 0.0, schein := 0.12) -> StandardMaterial3D:
	# leicht selbst leuchtend: so verschwinden sie im Dunkel der Gräber nicht
	return Deko.mat("fund_" + name, col, rauh, col, schein, metall)

static func netz(art: String) -> ArrayMesh:
	var key := "fundstueck_" + art
	if Deko.cache.has(key):
		return Deko.cache[key]
	var m := ArrayMesh.new()
	match art:
		"kelle":
			_kelle(m)
		"kamm":
			_kamm(m)
		"udjat":
			_udjat(m)
		"pinsel":
			_pinsel(m)
		"sistrum":
			_sistrum(m)
		"samen":
			_samen(m)
		"anch":
			_anch(m)
	Deko.cache[key] = m
	return m

static func _bronze() -> StandardMaterial3D:
	return stoff("bronze", Color(0.66, 0.44, 0.2), 0.32, 0.8, 0.16)

# Schöpfkelle aus Bronze: tiefe runde Schale, langer flacher Stiel, am Ende ein Haken mit Entenkopf zum Aufhängen
static func _kelle(m: ArrayMesh) -> void:
	var s := 1.35
	var g := Gestalt.new()
	var schale := []
	for p in [[0.0, 0.0], [0.05, 0.006], [0.085, 0.026], [0.104, 0.058], [0.108, 0.08], [0.1, 0.084], [0.092, 0.07], [0.078, 0.04], [0.045, 0.02], [0.0, 0.015]]:
		schale.append(Vector2(p[0], p[1]) * s)
	g.dreh(schale, Vector3(0, 0, 0.17 * s), 16)
	# Stiel: von der Schale schräg aufwärts, dann flach, am Ende der Haken nach unten
	var weg := []
	var breit := []
	for p in [[0.0, 0.074, 0.08], [0.0, 0.1, 0.0], [0.0, 0.112, -0.12], [0.0, 0.112, -0.24], [0.0, 0.1, -0.3], [0.0, 0.075, -0.325], [0.0, 0.05, -0.322]]:
		weg.append(Vector3(p[0], p[1], p[2]) * s)
	for i in weg.size():
		breit.append(Vector2(0.014 if i < 5 else 0.01, 0.006) * s)
	g.ringe(weg, breit, 6)
	g.ei(Vector3(0, 0.045, -0.31) * s, Vector3(0.014, 0.012, 0.024) * s, 6, 4)   # Entenkopf
	g.ei(Vector3(0, 0.036, -0.292) * s, Vector3(0.008, 0.006, 0.016) * s, 5, 3)  # Schnabel
	g.in_netz(m, _bronze())
	# ein Rest Wasser in der Schale glänzt
	var w := Gestalt.new()
	w.dreh([Vector2(0.0, 0.05), Vector2(0.085, 0.05)].map(func(v): return v * s), Vector3(0, 0, 0.17 * s), 14)
	w.in_netz(m, Deko.mat("fund_wasser", Color(0.1, 0.22, 0.26), 0.05, Color(0.3, 0.55, 0.6), 0.25, 0.4))

# Kamm aus Elfenbein, oben eine kleine Gazelle (so wie Merit sagt)
static func _kamm(m: ArrayMesh) -> void:
	var s := 1.6
	var g := Gestalt.new()
	var d := 0.012 * s
	g.platte(_skaliert([Vector2(-0.1, -0.02), Vector2(0.1, -0.02), Vector2(0.1, 0.052), Vector2(-0.1, 0.052)], s), d, Transform3D.IDENTITY, 0.02)
	for i in 13:
		var x := -0.09 + i * 0.015
		g.quader(Vector3(0.008, 0.011, 0.075) * s, Vector3(x, 0, -0.056) * s)
	var gazelle := [[-0.06, 0.05], [-0.05, 0.05], [-0.047, 0.084], [0.03, 0.084], [0.031, 0.05], [0.041, 0.05], [0.044, 0.09],
		[0.052, 0.104], [0.062, 0.124], [0.076, 0.129], [0.088, 0.121], [0.083, 0.134], [0.074, 0.142], [0.066, 0.17], [0.061, 0.168],
		[0.064, 0.14], [0.052, 0.122], [0.02, 0.112], [-0.045, 0.108], [-0.062, 0.114], [-0.06, 0.1], [-0.062, 0.084]]
	var pg := PackedVector2Array()
	for p in gazelle:
		pg.append(Vector2(p[0], p[1]) * s)
	g.platte(pg, d * 1.25, Transform3D.IDENTITY, 0.0)
	g.in_netz(m, stoff("elfenbein", Color(0.95, 0.9, 0.78), 0.45, 0.0, 0.14))
	var a := Gestalt.new()
	a.ei(Vector3(0.074, d * 1.25, 0.131) * s, Vector3(0.004, 0.002, 0.004) * s, 5, 3)
	a.in_netz(m, stoff("schwarz", Color(0.05, 0.04, 0.04), 0.4, 0.0, 0.0))

# Udjat-Amulett: Plakette aus türkiser Fayence, darauf das Auge des Horus, dazu das Lederband
static func _udjat(m: ArrayMesh) -> void:
	var s := 1.5
	var g := Gestalt.new()
	var d := 0.014 * s
	var platte := PackedVector2Array()
	for i in 24:
		var w := TAU * i / 24.0
		platte.append(Vector2(cos(w) * 0.115, sin(w) * 0.09 - 0.015) * s)
	g.platte(platte, d, Transform3D.IDENTITY, 0.06)
	g.in_netz(m, stoff("fayence", Color(0.16, 0.62, 0.66), 0.28, 0.1, 0.2))
	var k := Gestalt.new()
	var oben := Transform3D(Basis(), Vector3(0, d, 0))
	var auge := PackedVector2Array()
	for i in 13:     # Oberlid
		var t := float(i) / 12.0
		auge.append(Vector2(lerpf(-0.085, 0.085, t), 0.006 + sin(t * PI) * 0.042) * s)
	for i in range(11, 0, -1):    # Unterlid
		var t := float(i) / 12.0
		auge.append(Vector2(lerpf(-0.085, 0.085, t), 0.006 - sin(t * PI) * 0.03) * s)
	var innen := PackedVector2Array()
	# das Weiß des Auges bleibt die Fayence; gezeichnet werden Lidstrich, Pupille, Braue und die zwei Male darunter
	var mitte := Vector2(0, 0.008) * s
	k.platte(_band(auge.slice(0, 13), mitte, 0.009 * s), 0.004 * s, oben)
	var unten := auge.slice(12)
	unten.append(auge[0])
	k.platte(_band(unten, mitte, 0.008 * s), 0.004 * s, oben)
	for i in 16:
		var w := TAU * i / 16.0
		innen.append(Vector2(cos(w) * 0.026, sin(w) * 0.026 + 0.008) * s)
	k.platte(innen, 0.006 * s, oben)
	var braue := PackedVector2Array()
	for i in 9:
		var t := float(i) / 8.0
		braue.append(Vector2(lerpf(-0.08, 0.095, t), 0.062 + sin(t * PI) * 0.012) * s)
	for i in range(8, -1, -1):
		var t := float(i) / 8.0
		braue.append(Vector2(lerpf(-0.08, 0.095, t), 0.077 + sin(t * PI) * 0.012) * s)
	k.platte(braue, 0.005 * s, oben)
	k.platte(_skaliert([Vector2(-0.03, -0.02), Vector2(-0.018, -0.02), Vector2(-0.036, -0.088), Vector2(-0.05, -0.086)], s), 0.005 * s, oben)
	var spirale := []
	for i in 12:
		var t := float(i) / 11.0
		var w := t * 1.9 * PI
		var r := 0.03 * (1.0 - t * 0.55)
		spirale.append(Vector3(0.02 + t * 0.045 + sin(w) * r * 0.6, d + 0.004 * s, -0.025 - t * 0.05 - (1.0 - cos(w)) * r * 0.4) * s)
	k.rohr(spirale, 0.006 * s, 5)
	k.in_netz(m, stoff("lapis", Color(0.05, 0.09, 0.26), 0.35, 0.0, 0.08))
	# Lederband, locker daneben gelegt
	var band := Gestalt.new()
	var weg := []
	for i in 15:
		var w := TAU * i / 14.0
		weg.append(Vector3(0.02 + sin(w) * 0.16, 0.007, 0.21 + cos(w) * 0.1 - 0.1) * s)
	band.rohr(weg, 0.006 * s, 5, false)
	band.in_netz(m, stoff("leder", Color(0.34, 0.2, 0.1), 0.85, 0.0, 0.04))

# ein Band entlang einer offenen Linie (Lidstrich): die Linie selbst und daneben, zur Mitte hin versetzt
static func _band(linie: PackedVector2Array, mitte: Vector2, breite: float) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for p in linie:
		aus.append(p)
	for i in range(linie.size() - 1, -1, -1):
		aus.append(linie[i] + (mitte - linie[i]).normalized() * breite)
	return aus

# Binsenpinsel auf der Palette des Schreibers: Holzbrett mit zwei Farbnäpfen (schwarz und rot) und Schlitz
static func _pinsel(m: ArrayMesh) -> void:
	var s := 1.5
	var g := Gestalt.new()
	g.platte(_skaliert([Vector2(-0.17, -0.036), Vector2(0.17, -0.036), Vector2(0.17, 0.036), Vector2(-0.17, 0.036)], s), 0.018 * s, Transform3D.IDENTITY, 0.03)
	g.in_netz(m, stoff("palette", Color(0.72, 0.56, 0.36), 0.8, 0.0, 0.08))
	var schwarz := Gestalt.new()
	schwarz.dreh([Vector2(0.0, 0.0185), Vector2(0.017, 0.0185)].map(func(v): return v * s), Vector3(0.13, 0, 0.0) * s, 10)
	schwarz.quader(Vector3(0.17, 0.002, 0.012) * s, Vector3(-0.055, 0.018, 0) * s)
	schwarz.in_netz(m, stoff("russ", Color(0.04, 0.035, 0.03), 0.3, 0.0, 0.0))
	var rot := Gestalt.new()
	rot.dreh([Vector2(0.0, 0.0185), Vector2(0.017, 0.0185)].map(func(v): return v * s), Vector3(0.085, 0, 0.0) * s, 10)
	rot.in_netz(m, stoff("ocker", Color(0.62, 0.14, 0.08), 0.6, 0.0, 0.1))
	var b := Gestalt.new()
	b.rohr([Vector3(-0.2, 0.008, 0.075) * s, Vector3(0.13, 0.008, 0.098) * s], 0.0065 * s, 6)
	b.in_netz(m, stoff("binse", Color(0.62, 0.6, 0.34), 0.75, 0.0, 0.08))
	var spitze := Gestalt.new()
	spitze.rohr([Vector3(0.13, 0.008, 0.098) * s, Vector3(0.16, 0.008, 0.1) * s, Vector3(0.175, 0.008, 0.101) * s], [0.0075 * s, 0.006 * s, 0.001], 6)
	spitze.in_netz(m, stoff("russ", Color(0.04, 0.035, 0.03), 0.3, 0.0, 0.0))

# Sistrum der Hathor: Griff mit dem Kopf der Göttin, darüber der Bügel mit drei Stäben und klirrenden Plättchen
static func _sistrum(m: ArrayMesh) -> void:
	var s := 1.45
	var y := 0.018 * s
	var g := Gestalt.new()
	g.rohr([Vector3(0, y, -0.22 * s), Vector3(0, y, -0.05 * s)], [0.017 * s, 0.014 * s], 8)
	for z in [-0.2, -0.12]:
		g.rohr([Vector3(0, y, z * s - 0.006), Vector3(0, y, z * s + 0.006)], 0.021 * s, 8)
	g.ei(Vector3(0, y, -0.02 * s), Vector3(0.042, 0.02, 0.036) * s, 10, 5)        # Kopf der Hathor
	for sx in [-1.0, 1.0]:
		g.ei(Vector3(sx * 0.045, y, -0.01) * s, Vector3(0.012, 0.008, 0.02) * s, 6, 4)   # Kuhohren
	var buegel := []
	for i in 15:
		var w := PI * i / 14.0
		buegel.append(Vector3(cos(w) * 0.052, y / s, 0.03 + sin(w) * 0.16) * s)
	g.rohr(buegel, 0.011 * s, 6)
	for z in [0.07, 0.115, 0.16]:
		var halb := 0.052 * sqrt(maxf(0.0, 1.0 - pow((z - 0.03) / 0.16, 2.0))) + 0.012
		g.rohr([Vector3(-halb, y / s, z) * s, Vector3(halb, y / s, z) * s], 0.004 * s, 5)
		for sx in [-0.4, 0.4]:
			g.dreh([Vector2(0.0, 0.0), Vector2(0.014, 0.002), Vector2(0.014, 0.004), Vector2(0.0, 0.006)].map(func(v): return v * s), Vector3(sx * halb, y / s - 0.003, z) * s, 8)
	g.in_netz(m, stoff("sistrum", Color(0.78, 0.56, 0.22), 0.3, 0.85, 0.18))
	var a := Gestalt.new()
	for sx in [-1.0, 1.0]:
		a.ei(Vector3(sx * 0.016, y + 0.017 * s, -0.012 * s), Vector3(0.006, 0.003, 0.004) * s, 5, 3)
	a.in_netz(m, stoff("schwarz", Color(0.05, 0.04, 0.04), 0.4, 0.0, 0.0))

# Beutel aus Leinen, mit einer Schnur zugebunden; ein paar Lotossamen sind herausgefallen
static func _samen(m: ArrayMesh) -> void:
	var s := 1.4
	var g := Gestalt.new()
	var prof := []
	for p in [[0.0, 0.0], [0.07, 0.008], [0.092, 0.04], [0.088, 0.08], [0.056, 0.112], [0.03, 0.122], [0.034, 0.132], [0.052, 0.152], [0.04, 0.158], [0.0, 0.146]]:
		prof.append(Vector2(p[0], p[1]) * s)
	g.dreh(prof, Vector3.ZERO, 14, Vector2(1.0, 0.86))
	g.in_netz(m, stoff("leinen", Color(0.86, 0.8, 0.64), 0.9, 0.0, 0.1))
	var schnur := Gestalt.new()
	var weg := []
	for i in 13:
		var w := TAU * i / 12.0
		weg.append(Vector3(cos(w) * 0.033, 0.124, sin(w) * 0.03) * s)
	weg.append(Vector3(0.05, 0.11, 0.02) * s)
	weg.append(Vector3(0.09, 0.012, 0.05) * s)
	weg.append(Vector3(0.14, 0.006, 0.03) * s)
	schnur.rohr(weg, 0.004 * s, 5, false)
	schnur.in_netz(m, stoff("schnur", Color(0.45, 0.28, 0.12), 0.9, 0.0, 0.04))
	var k := Gestalt.new()
	var rs := RandomNumberGenerator.new()
	rs.seed = 5
	for i in 7:
		var w := rs.randf_range(-0.9, 0.9)
		var r := rs.randf_range(0.11, 0.17)
		k.ei(Vector3(sin(w) * r, 0.009, cos(w) * r) * s, Vector3(0.011, 0.009, 0.014) * s, 6, 4)
	k.in_netz(m, stoff("lotossamen", Color(0.3, 0.24, 0.14), 0.5, 0.0, 0.06))

# Anch aus Bronze, flach im Sand
static func _anch(m: ArrayMesh) -> void:
	var s := 1.5
	var g := Gestalt.new()
	var d := 0.016 * s
	g.platte(_skaliert([Vector2(-0.026, -0.17), Vector2(0.026, -0.17), Vector2(0.015, 0.0), Vector2(-0.015, 0.0)], s), d, Transform3D.IDENTITY, 0.08)
	g.platte(_skaliert([Vector2(-0.085, -0.005), Vector2(-0.015, 0.002), Vector2(0.015, 0.002), Vector2(0.085, -0.005), Vector2(0.085, 0.036), Vector2(0.015, 0.026), Vector2(-0.015, 0.026), Vector2(-0.085, 0.036)], s), d, Transform3D.IDENTITY, 0.06)
	var schlaufe := []
	for i in 21:
		var w := TAU * i / 20.0 - PI / 2
		schlaufe.append(Vector3(cos(w) * 0.042, d / s * 0.5 + 0.002, 0.082 + sin(w) * 0.056) * s)
	g.rohr(schlaufe, 0.013 * s, 6, false)
	g.in_netz(m, _bronze())

static func _skaliert(pts: Array, s: float) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for p in pts:
		aus.append(p * s)
	return aus
