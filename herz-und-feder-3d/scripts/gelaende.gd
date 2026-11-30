class_name Gelaende extends RefCounted
# Gelände des Freilands (4.4): Die Wüste ist keine Ebene mehr. Gelaende.hoehe(x, z) gibt die Höhe des Bodens in Metern;
# alles, was steht oder geht, folgt ihr (Figur, Gegner, Leute, Tiere, Beute, Geschosse, Mauszeiger, Kamera).
# Die Wegsuche bleibt das flache Raster der Karte.
#
# Woraus die Höhe besteht (bauen):
#   Dünen     Kämme quer zum Wind, mit langem Luvhang und steilem Lee; die Kämme schlängeln sich (verzerrtes Rauschen)
#             und laufen in Dünenfeldern aus. Dazu weite Wellen, einzelne Rücken und flache Senken.
#   Oase      Die Becken liegen in einer Mulde: ein Wall aus Sand ringsum, das Wasser am tiefsten Punkt.
#   Rand      Jenseits der Karte steigen die Dünen hoch an und verdunkeln sich in die Nacht: kein Schnitt mehr.
#   Flach     An Mauern, Häusern, Wegen, Becken, Orten zum Handeln, Truhen, Lagerfeuern, am Eingang und in der Arena des
#             Hüters ist der Boden eben (Höhe 0), weich übergeblendet über einige Meter. Gemessen wird der Abstand zu
#             allem Flachen mit einer Abstandskarte (zwei Durchläufe über das Raster).
#   Verwehung An Mauerfüßen liegt eine Handbreit Sand angeweht: Die harte Linie zwischen Mauer und Boden verschwindet.
#
# Das Höhenraster hat einen Stützpunkt je Meter. Daraus entstehen das Bodennetz (Stücke zu 12 m, ebene Stücke grob),
# eine Höhentextur für Shader (Bodenzeichen, Vogelschatten: globale Shader-Werte gelaende_hoehe und gelaende_feld) und
# eine Maske für den Boden-Shader (R Pflaster, G Weg, B nasser Sand, A Geröll): Pflaster und Sand gehen dort mit
# Rauschen ineinander über statt an Zellkanten.
# Am Ende des Aufbaus setzt auf_boden alles Platzierte auf den Boden (main.gd ruft es nach leben.bauen()).

const RAND := 32.0          # Meter Gelände jenseits der Karte
# Stützpunkte je Netzstück. 4.6.2: 12 statt 32. Der Kompatibilitäts-Renderer nimmt höchstens acht Lichter je Ding;
# ein 32-m-Stück erreichten um den Eingang neun und mehr (Feuerschalen, Irrlichter, Laterne). Was darüber ist, fällt
# weg, und ein Lichtkreis endet dann als gerade Kante an der Stückgrenze. Kleine Stücke tragen höchstens sieben, und
# jeder Bildpunkt rechnet nur die Lichter seines Stücks: auch billiger. Die Kamera zeichnet nur, was sie sieht.
const STUECK := 12
const WIND := Vector2(0.83, 0.56)
const FLACH_VON := 0.4      # bis hierher (m) ganz eben um Flaches ...
const FLACH_BIS := 10.0     # ... ab hier volle Höhe
# Farbe des Sandes (4.6.2): warm und hell genug, dass er unter dem blauen Mond nicht grau wird. Bis 4.6.1 wurde das
# Sandfoto noch einmal mit Sandfarbe getönt; doppelt getönt war es orange und im Mondlicht braungrau.
const SAND := Color(0.84, 0.70, 0.42)
const FLECKEN := 0.42       # Stärke der Farbflecken in den Ecken (bis 4.6.1: 0,55, von oben wirkten sie wie Schmutz)

static var an := false
static var hf := PackedFloat32Array()
static var nx := 0
static var nz := 0
static var x0 := 0.0
static var z0 := 0.0
static var maske_bild: Image
static var hoehe_tex: ImageTexture
static var maske_tex: ImageTexture

# ---------------------------------------------------------------- Abfragen
static func hoehe(x: float, z: float) -> float:
	if not an:
		return 0.0
	var fx := clampf(x - x0, 0.0, nx - 1.001)
	var fz := clampf(z - z0, 0.0, nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var i := iz * nx + ix
	return lerpf(lerpf(hf[i], hf[i + 1], tx), lerpf(hf[i + nx], hf[i + nx + 1], tx), tz)

static func normale(x: float, z: float) -> Vector3:
	if not an:
		return Vector3.UP
	return Vector3(hoehe(x - 0.5, z) - hoehe(x + 0.5, z), 1.0, hoehe(x, z - 0.5) - hoehe(x, z + 0.5)).normalized()

# Standhöhe einer Figur (Feinschliff 4.5): Am Hang sinkt sie etwas in den Sand ein, statt mit dem talseitigen Fuß
# in der Luft zu stehen (die Figur steht senkrecht, ihre Füße liegen gut eine Handbreit vor und hinter der Mitte).
const EINSINKEN := 0.3        # Meter je Einheit Steigung (tan), höchstens bei Steigung 0,6

static func stand(x: float, z: float) -> float:
	if not an:
		return 0.0
	var n := normale(x, z)
	var steig := clampf(Vector2(n.x, n.z).length() / maxf(n.y, 0.3), 0.0, 0.6)
	return hoehe(x, z) - steig * EINSINKEN

# Schnitt eines Strahls mit dem Boden (Mauszeiger): von der Ebene y = 0 aus ein paar Schritte nachgebessert
static func strahl(von: Vector3, dir: Vector3) -> Vector3:
	if absf(dir.y) < 0.001:
		return von
	var t := -von.y / dir.y
	if an:
		for i in 6:
			var p := von + dir * t
			t = (hoehe(p.x, p.z) - von.y) / dir.y
	return von + dir * t

# Geschoss über Grund: hält die Flughöhe, mit der es abgeschossen wurde (main.gd › _shots_tick, Bolzen)
static func ueber_grund(n: Node3D, b: Dictionary) -> void:
	if not an:
		return
	var p := n.global_position
	var h := hoehe(p.x, p.z)
	if not b.has("ueber"):
		b["ueber"] = p.y - h
	n.global_position.y = h + float(b.ueber)

# unsichtbarer Boden für Gliederpuppen und Scherben (physik.gd): im Freiland das Höhenraster statt der Ebene
static func physik_boden(cs: CollisionShape3D) -> void:
	if not an:
		return
	var hm := HeightMapShape3D.new()
	hm.map_width = nx
	hm.map_depth = nz
	hm.map_data = hf
	cs.shape = hm
	cs.position = Vector3(x0 + (nx - 1) * 0.5, 0.0, z0 + (nz - 1) * 0.5)

static func aus() -> void:
	an = false
	hf = PackedFloat32Array()
	var leer := Image.create(1, 1, false, Image.FORMAT_RH)
	_globale(ImageTexture.create_from_image(leer), Vector4.ZERO)

static func _globale(tex: Texture2D, feld: Vector4) -> void:
	RenderingServer.global_shader_parameter_set("gelaende_hoehe", tex)
	RenderingServer.global_shader_parameter_set("gelaende_feld", feld)

# ---------------------------------------------------------------- Aufbau
# Aufbau in Schritten (4.6.2): Jeder Schritt lässt sich einzeln aufrufen, etwa einer je Bild, damit der Aufbau im
# Browser nicht in einem Stück hängt (bauen ruft alle nacheinander). Die Reihenfolge ist fest; der Zwischenstand liegt
# in _b. Die Rechenzeit je Schritt steht in zeiten (Millisekunden) und im Protokoll.
#   raster   Rauschen anlegen (zwei randi()), was eben bleibt, Pflaster und Weg je Stützpunkt
#   abstand  Abstandskarten zu allem Flachen und zu den Mauern
#   hoehe    Höhe, Maske für den Boden-Shader, Farbe der Ecken; danach gilt hoehe(x, z)
#   netz     Texturen, Bodennetz, Geröll
const SCHRITTE := ["raster", "abstand", "hoehe", "netz"]
static var zeiten := {}
static var _b := {}
static var ecken := 0         # Ecken des Bodennetzes (Spieltest, Protokoll)

static func bauen(g: Node, k: Karte) -> void:
	for i in SCHRITTE.size():
		await schritt(g, k, i)

# Jeder Schritt gibt unterwegs Bilder frei (Aufbau.atem, 4.6.3): Im Browser stand sonst bei jedem Schritt das Bild
# (Protokoll vom 30.11.: Netz 4,1 s, Höhe 3,3 s an einem Stück). Die Zeiten zählen nur das Rechnen, nicht die Bilder.
static var _pause := 0
static func _atem(g: Node) -> void:
	var u := Time.get_ticks_usec()
	await Aufbau.atem(g)
	_pause += Time.get_ticks_usec() - u

static func schritt(g: Node, k: Karte, i: int) -> void:
	var u := Time.get_ticks_usec()
	_pause = 0
	match i:
		0: await _schritt_raster(g, k)
		1: await _schritt_abstand(g)
		2: await _schritt_hoehe(g, k)
		3: await _schritt_netz(g, k)
	zeiten[SCHRITTE[i]] = (Time.get_ticks_usec() - u - _pause) / 1000.0
	if i == SCHRITTE.size() - 1:
		_b.clear()
		var summe := 0.0
		for t in zeiten.values():
			summe += t
		Protokoll.schreib("GELAENDE %d × %d Punkte, %d Ecken im Netz · %.0f ms (Raster %.0f, Abstand %.0f, Höhe %.0f, Netz %.0f)" % [
			nx, nz, ecken, summe, zeiten.raster, zeiten.abstand, zeiten.hoehe, zeiten.netz])

static func _schritt_raster(g: Node, k: Karte) -> void:
	var C := Karte.CELL
	var bw := Karte.GW * C
	var bh := Karte.GH * C
	x0 = -RAND
	z0 = -RAND
	nx = int(bw + 2.0 * RAND) + 1
	nz = int(bh + 2.0 * RAND) + 1
	var n := nx * nz
	# Rauschen: so viele randi() wie früher in welt.gd › _ground (gleiche Karte bei gleichem --seed)
	var s1 := randi()
	var s2 := randi()
	_b.nb = _rausch(s1, 0.012)        # weite Wellen
	_b.nw = _rausch(s1 + 1, 0.02)     # verbiegt die Dünenkämme
	_b.nf = _rausch(s1 + 2, 0.016)    # Dünenfelder: wo Kämme stehen und wo sie auslaufen
	_b.nr = _rausch(s1 + 3, 0.018)    # einzelne Rücken
	_b.nv = _rausch(s1 + 4, 0.35)     # Verwehung und Geröll ungleichmäßig
	_b.nc = _rausch(s2, 0.035)        # Farbflecken (wie bisher)
	_b.nc2 = _rausch(s2 + 1, 0.16)
	# --- was eben bleiben muss: Startwerte der Abstandskarte (0 auf Flachem, negativ = Halbmesser um einen Punkt)
	var flach := PackedFloat32Array()
	flach.resize(n)
	flach.fill(1e6)
	var mauer := PackedFloat32Array()
	mauer.resize(n)
	mauer.fill(1e6)
	var pfl := PackedByteArray()     # Pflaster und Weg je Stützpunkt (Anteil der angrenzenden Zellen, 0–255)
	pfl.resize(n * 2)
	for cy in Karte.GH:
		for cx in Karte.GW:
			var f := k.flr[Karte.gi(cx, cy)]
			var w := k.wall(cx, cy)
			if not w and f == 0:
				continue
			for dz in 3:
				for dx in 3:
					var i := _idx(cx * C + dx, cy * C + dz)
					flach[i] = 0.0
					if w:
						mauer[i] = 0.0
	# Pflaster/Weg: Anteil der Zellen, die einen Stützpunkt berühren (Ecken 1/4, Kanten 1/2). Welche Zellen eine
	# Spalte und eine Zeile berühren, steht vorab in Listen (4.6.2: vorher je Punkt neu gerechnet, das kostete).
	var spalten := []
	for ix in nx:
		spalten.append(_zellen(x0 + ix, C))
	var zeilen := []
	for iz in nz:
		zeilen.append(_zellen(z0 + iz, C))
	for iz in nz:
		if iz % 24 == 0:
			await _atem(g)
		var zz: Array = zeilen[iz]
		var zeile_aus := true    # ganze Zeile außerhalb der Karte: dort liegt kein Pflaster
		for cz in zz:
			if cz >= 0 and cz < Karte.GH:
				zeile_aus = false
		if zeile_aus:
			continue
		for ix in nx:
			var xs: Array = spalten[ix]
			var a := 0.0
			var b := 0.0
			for cz in zz:
				for cx in xs:
					if Karte.in_grid(cx, cz):
						var f := k.flr[Karte.gi(cx, cz)]
						if f == 2:
							a += 1.0
						elif f == 3:
							b += 1.0
			if a + b == 0.0:
				continue
			var cnt := float(zz.size() * xs.size())
			var i := iz * nx + ix
			pfl[i * 2] = int(a / cnt * 255.0)
			pfl[i * 2 + 1] = int(b / cnt * 255.0)
	_pflaster_bis_mauer(k, pfl)
	# Punkte mit Halbmesser: [Zelle, Meter]
	var punkte := [[k.start, 6.0], [k.lair, 10.0]]
	for p in k.pools:
		punkte.append([p.p, float(p.r) * C + 1.6])
	for s in k.sites:
		punkte.append([s.p, 2.6])
	for c in k.chests:
		punkte.append([c.p, 1.6])
	for p in k.casks:
		punkte.append([p, 1.2])
	for d in k.deko:
		punkte.append([d.p, {"palme": 1.0, "obelisk": 2.2, "anubis": 2.4, "koloss": 3.0}.get(d.kind, 2.0)])
	for o in k.obst:
		if o.kind == "d" or o.kind == "tomb":
			punkte.append([o.p, float(o.r) * C + 0.8])
	for sp in k.spots:
		if sp.get("style", "") == "lager":
			punkte.append([sp.p, 4.5])
	for pr in punkte:
		var wp: Vector2 = pr[0] * C
		var i := _idx(wp.x, wp.y)
		if i >= 0:
			flach[i] = minf(flach[i], -float(pr[1]))
	_b.flach = flach
	_b.mauer = mauer
	_b.pfl = pfl

static func _schritt_abstand(g: Node) -> void:
	await _abstand(_b.flach, g)
	await _abstand(_b.mauer, g)

static func _schritt_hoehe(g: Node, k: Karte) -> void:
	var C := Karte.CELL
	var bw := Karte.GW * C
	var bh := Karte.GH * C
	var n := nx * nz
	var nb: FastNoiseLite = _b.nb
	var nw: FastNoiseLite = _b.nw
	var nf: FastNoiseLite = _b.nf
	var nr: FastNoiseLite = _b.nr
	var nv: FastNoiseLite = _b.nv
	var nc: FastNoiseLite = _b.nc
	var nc2: FastNoiseLite = _b.nc2
	var flach: PackedFloat32Array = _b.flach
	var mauer: PackedFloat32Array = _b.mauer
	var pfl: PackedByteArray = _b.pfl
	# Becken vorab als Listen (Mitte, Halbmesser in Metern): kein Nachschlagen in Wörterbüchern je Punkt
	var becken_m := PackedVector2Array()
	var becken_r := PackedFloat32Array()
	for p in k.pools:
		becken_m.append(p.p * C)
		becken_r.append(float(p.r) * C)
	var nb_ := becken_m.size()
	hf = PackedFloat32Array()
	hf.resize(n)
	var maske := PackedByteArray()
	maske.resize(n * 4)
	var farbe := PackedColorArray()
	farbe.resize(n)
	for iz in nz:
		if iz % 8 == 0:
			await _atem(g)
		for ix in nx:
			var i := iz * nx + ix
			var x: float = x0 + ix
			var z: float = z0 + iz
			# Abstand zum Rand der Karte (außen positiv)
			var ax := maxf(-x, x - bw)
			var az := maxf(-z, z - bh)
			var sd := Vector2(maxf(ax, 0.0), maxf(az, 0.0)).length() + minf(maxf(ax, az), 0.0)
			var m := smoothstep(FLACH_VON, FLACH_BIS, flach[i])
			var vw := 0.5 + 0.5 * nv.get_noise_2d(x, z)
			var roh := 0.0
			# auf Flachem (m = 0) bleibt die Höhe 0: dort sparen wir uns die Dünen
			if m > 0.0:
				# Dünen: Kämme quer zum Wind, geschlängelt
				var wx := nw.get_noise_2d(x, z) * 11.0
				var wz := nw.get_noise_2d(x + 517.0, z - 291.0) * 11.0
				var ph := ((x + wx) * WIND.x + (z + wz) * WIND.y) / 24.0 + nb.get_noise_2d(x * 0.7, z * 0.7) * 0.5
				var s := ph - floorf(ph)
				var duene := smoothstep(0.0, 0.68, s) if s < 0.68 else 1.0 - smoothstep(0.68, 1.0, s)
				var feld := clampf(0.25 + nf.get_noise_2d(x, z) * 1.1, 0.0, 1.0)
				var r := 1.0 - absf(nr.get_noise_2d(x, z))
				roh = duene * 1.9 * feld + nb.get_noise_2d(x, z) * 1.2 + pow(r, 5.0) * 1.5 - 0.45
				# jenseits der Karte höhere Dünen, die ansteigen
				roh *= 1.0 + 1.3 * smoothstep(0.0, 24.0, sd)
				roh += 6.5 * smoothstep(-12.0, 30.0, sd)
			# Wall um die Oase, nasser Sand am Wasser
			var nass := 0.0
			for j in nb_:
				var dm := Vector2(x, z).distance_to(becken_m[j]) - becken_r[j]
				if m > 0.0:
					roh += 1.2 * exp(-pow((dm - 7.5) / 4.5, 2.0))
				nass = maxf(nass, 1.0 - smoothstep(0.0, 2.6 + vw * 1.4, dm - 0.5))
			var pa := pfl[i * 2] / 255.0
			var pw := pfl[i * 2 + 1] / 255.0
			var nah := 1.0 - smoothstep(0.0, 2.2, mauer[i])
			var verweht := 0.3 * nah * (0.45 + 0.55 * vw) * (1.0 - clampf(pa + pw, 0.0, 1.0))
			hf[i] = roh * m + verweht
			# Maske für den Boden-Shader
			var geroell := nah * (0.35 + 0.65 * vw) if mauer[i] > 0.01 else 0.0
			maske[i * 4] = pfl[i * 2]
			maske[i * 4 + 1] = pfl[i * 2 + 1]
			maske[i * 4 + 2] = int(nass * 255.0)
			maske[i * 4 + 3] = int(clampf(geroell, 0.0, 1.0) * 255.0)
			# Farbflecken (hellere Verwehungen, dunklere Senken), Alpha: Übergang in die Nacht am Rand
			var cn: float = nc.get_noise_2d(x, z) * 0.75 + nc2.get_noise_2d(x, z) * 0.25
			var v := clampf(0.84 + cn * FLECKEN, 0.6, 1.2)
			farbe[i] = Color(v, v * (0.97 + cn * 0.06), v * (0.92 - cn * 0.1), smoothstep(4.0, RAND - 4.0, sd))
	# Kämme etwas heller (feiner, trockener Sand), Senken etwas dunkler
	for iz in range(2, nz - 2):
		if iz % 24 == 0:
			await _atem(g)
		for ix in range(2, nx - 2):
			var i := iz * nx + ix
			var mitte := (hf[i - 2] + hf[i + 2] + hf[i - 2 * nx] + hf[i + 2 * nx]) * 0.25
			var f := clampf(1.0 + (hf[i] - mitte) * 0.9, 0.85, 1.15)
			if f != 1.0:
				var c := farbe[i]
				farbe[i] = Color(c.r * f, c.g * f, c.b * f, c.a)
	_b.maske = maske
	_b.farbe = farbe
	an = true

static func _schritt_netz(g: Node, k: Karte) -> void:
	maske_bild = Image.create_from_data(nx, nz, false, Image.FORMAT_RGBA8, _b.maske)
	maske_tex = ImageTexture.create_from_image(maske_bild)
	await _atem(g)
	var hb := Image.create_from_data(nx, nz, false, Image.FORMAT_RF, hf.to_byte_array())
	hb.convert(Image.FORMAT_RH)
	hoehe_tex = ImageTexture.create_from_image(hb)
	await _atem(g)
	var feld4 := Vector4(x0 - 0.5, z0 - 0.5, 1.0 / nx, 1.0 / nz)
	_globale(hoehe_tex, feld4)
	await _atem(g)
	await _netz(g, _b.farbe, feld4)
	await _atem(g)
	_geroell(g, k)

# Pflaster der Häuser nur bis zur Mauer (Feinschliff 4.5): Die Hauszellen sind ganz gepflastert (karte.gd, flr 2), die
# dünne Mauer steht aber in der Mitte der Randzellen. Stützpunkte außerhalb der Mauerlinie bekommen kein Pflaster, die
# auf der Linie nur einen Hauch: So liegt die Kante (mit dem Rauschen des Shaders) unter der Mauer, außen Sand und
# angewehter Saum, innen ein sandiger Rand. An Tür und Bresche (keine Mauerzelle) bleibt es, wie es war.
const PFLASTER_LINIE := 38   # Wert auf der Mauerlinie (von 255)

static func _pflaster_bis_mauer(k: Karte, pfl: PackedByteArray) -> void:
	var C := Karte.CELL
	for b in k.bauten:
		var ax0: float = (b.x + 0.5) * C
		var ax1: float = (b.x + b.w - 0.5) * C
		var az0: float = (b.y + 0.5) * C
		var az1: float = (b.y + b.h - 0.5) * C
		for wz in range(int(b.y * C), int((b.y + b.h) * C) + 1):
			for wx in range(int(b.x * C), int((b.x + b.w) * C) + 1):
				var d: float = minf(minf(wx - ax0, ax1 - wx), minf(wz - az0, az1 - wz))
				if d > 0.01:
					continue
				var cx := clampi(int(floorf(wx / C)), b.x, b.x + b.w - 1)
				var cz := clampi(int(floorf(wz / C)), b.y, b.y + b.h - 1)
				if not k.wall(cx, cz):
					continue
				var i := _idx(wx, wz)
				if i >= 0:
					pfl[i * 2] = 0 if d < -0.01 else mini(pfl[i * 2], PFLASTER_LINIE)

static func _rausch(s: int, f: float) -> FastNoiseLite:
	var no := FastNoiseLite.new()
	no.seed = s
	no.frequency = f
	return no

static func _idx(x: float, z: float) -> int:
	var ix := int(roundf(x - x0))
	var iz := int(roundf(z - z0))
	if ix < 0 or iz < 0 or ix >= nx or iz >= nz:
		return -1
	return iz * nx + ix

# Zellen, die eine Koordinate berührt: auf einer Zellgrenze zwei, sonst eine
static func _zellen(w: float, C: float) -> Array:
	var q := w / C
	if absf(q - roundf(q)) < 0.01:
		return [int(roundf(q)) - 1, int(roundf(q))]
	return [int(floorf(q))]

# Abstandskarte in zwei Durchläufen (Schritte 1 und √2): Startwerte bleiben, alles andere wird Abstand in Metern
static func _abstand(d: PackedFloat32Array, g: Node = null) -> void:
	const D := 1.4142
	for iz in nz:
		if g and iz % 32 == 0:
			await _atem(g)
		for ix in nx:
			var i := iz * nx + ix
			var v := d[i]
			if ix > 0:
				v = minf(v, d[i - 1] + 1.0)
			if iz > 0:
				v = minf(v, d[i - nx] + 1.0)
				if ix > 0:
					v = minf(v, d[i - nx - 1] + D)
				if ix < nx - 1:
					v = minf(v, d[i - nx + 1] + D)
			d[i] = v
	for iz in range(nz - 1, -1, -1):
		if g and iz % 32 == 0:
			await _atem(g)
		for ix in range(nx - 1, -1, -1):
			var i := iz * nx + ix
			var v := d[i]
			if ix < nx - 1:
				v = minf(v, d[i + 1] + 1.0)
			if iz < nz - 1:
				v = minf(v, d[i + nx] + 1.0)
				if ix < nx - 1:
					v = minf(v, d[i + nx + 1] + D)
				if ix > 0:
					v = minf(v, d[i + nx - 1] + D)
			d[i] = v

# ---------------------------------------------------------------- Bodennetz
# In Stücken zu 12 m (STUECK); ebene Stücke mit 4 m Kantenlänge, sonst 1 m
# (bei „Grafik niedrig“ 2 m). Ebene Stücke haben am Rand Höhe 0 wie ihre Nachbarn: keine Risse.
static func _netz(g: Node, farbe: PackedColorArray, feld4: Vector4) -> void:
	var mat: ShaderMaterial = g.boden_mat("sand_aussen", true)
	await _atem(g)
	mat.set_shader_parameter("gelaende", true)
	mat.set_shader_parameter("maske", maske_tex)
	mat.set_shader_parameter("maske_feld", feld4)
	# Sand ohne Foto (4.6.2): Farbe, Korn und Rippel rechnet boden.gdshader selbst
	mat.set_shader_parameter("sand_farbe", SAND)
	mat.set_shader_parameter("tex_korn", load("res://textures/sandkorn.png"))
	await _atem(g)
	var pf: StandardMaterial3D = g.surf("pflaster")
	await _atem(g)
	var we: StandardMaterial3D = g.surf("weg")
	await _atem(g)
	if pf:
		mat.set_shader_parameter("tex_pflaster", pf.albedo_texture)
		mat.set_shader_parameter("tex_pflaster_n", pf.normal_texture)
		mat.set_shader_parameter("tint_pflaster", pf.albedo_color)
		mat.set_shader_parameter("tint_weg", we.albedo_color if we else pf.albedo_color)
		mat.set_shader_parameter("periode_pflaster", float(pf.get_meta("period")))
		var art: Array = g.BODEN_ART.get("t06_pflaster", [2, Vector2.ZERO, Vector2.ZERO])
		mat.set_shader_parameter("pflaster_a", art[1])
		mat.set_shader_parameter("pflaster_b", art[2])
	# Die Normalen jeder Ecke kommen aus dem 1-m-Raster (Nachbarn links, rechts, vorn, hinten), auch über Stückgrenzen
	# hinweg: Nachbarstücke haben an ihrer Naht dieselben Normalen, das Licht läuft ohne Kante durch. (4.6.2: Die
	# grobe Stufe greift in der Praxis nie, weil die Grafikstufe erst nach dem Bau der Welt gesetzt wird; sie wäre
	# dank dieser Normalen ebenfalls glatt.)
	var fein := 2 if g.low_gfx else 1
	ecken = 0
	await _atem(g)
	for sz in range(0, nz - 1, STUECK):
		for sx in range(0, nx - 1, STUECK):
			var ex := mini(sx + STUECK, nx - 1)
			var ez := mini(sz + STUECK, nz - 1)
			var eben := true
			for iz in range(sz, ez + 1):
				for ix in range(sx, ex + 1):
					var i := iz * nx + ix
					if absf(hf[i]) > 0.004 or farbe[i].a > 0.001:
						eben = false
						break
				if not eben:
					break
			var schritt := 4 if eben and (ex - sx) % 4 == 0 and (ez - sz) % 4 == 0 else fein
			var mi := MeshInstance3D.new()
			mi.mesh = _stueck(sx, sz, ex, ez, schritt, farbe, mat)
			mi.set_meta("gelaende_fest", true)
			g.add_child(mi)
			await _atem(g)

# wie viele Punktlichter ein Stück erreichen (Spieltest, Fotos): sichtbare OmniLight3D, deren Kugel den Kasten schneidet
static func lichter_an(g: Node, bx: AABB) -> int:
	var n := 0
	for l in g.find_children("*", "OmniLight3D", true, false):
		if not l.is_visible_in_tree() or l.light_energy <= 0.0:
			continue
		var p: Vector3 = l.global_position
		var nah := p.clamp(bx.position, bx.end)
		if nah.distance_to(p) < l.omni_range:
			n += 1
	return n

static func _stueck(sx: int, sz: int, ex: int, ez: int, schritt: int, farbe: PackedColorArray, mat: Material) -> ArrayMesh:
	var xs := range(sx, ex + 1, schritt)
	if xs[-1] != ex:
		xs.append(ex)
	var zs := range(sz, ez + 1, schritt)
	if zs[-1] != ez:
		zs.append(ez)
	# Felder vorab in voller Größe (4.6.2): Anhängen Punkt für Punkt kostete im Browser spürbar Zeit
	var w: int = xs.size()
	var anz: int = w * zs.size()
	var v := PackedVector3Array()
	v.resize(anz)
	var nr := PackedVector3Array()
	nr.resize(anz)
	var co := PackedColorArray()
	co.resize(anz)
	var uv := PackedVector2Array()
	uv.resize(anz)
	var tg := PackedFloat32Array()
	tg.resize(anz * 4)
	var j := 0
	for iz in zs:
		var oben: int = maxi(iz - 1, 0) * nx
		var unten: int = mini(iz + 1, nz - 1) * nx
		var z: float = z0 + iz
		for ix in xs:
			var i: int = iz * nx + ix
			var x: float = x0 + ix
			v[j] = Vector3(x, hf[i], z)
			var l: float = hf[iz * nx + maxi(ix - 1, 0)]
			var r: float = hf[iz * nx + mini(ix + 1, nx - 1)]
			nr[j] = Vector3(l - r, 2.0, hf[oben + ix] - hf[unten + ix]).normalized()
			co[j] = farbe[i]
			uv[j] = Vector2(x, z)
			tg[j * 4] = 1.0
			tg[j * 4 + 3] = 1.0
			j += 1
	var idx := PackedInt32Array()
	idx.resize((w - 1) * (zs.size() - 1) * 6)
	var q := 0
	for jz in zs.size() - 1:
		for i in w - 1:
			var a := jz * w + i
			idx[q] = a
			idx[q + 1] = a + 1
			idx[q + 2] = a + w
			idx[q + 3] = a + 1
			idx[q + 4] = a + w + 1
			idx[q + 5] = a + w
			q += 6
	ecken += v.size()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_TANGENT] = tg
	arr[Mesh.ARRAY_COLOR] = co
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, mat)
	return am

# ---------------------------------------------------------------- Geröll an Mauerfüßen
# Steine und Scherben, die von den Mauern gefallen sind: ein Zeichenaufruf für alle (MultiMesh mit dem Felsnetz).
static func _geroell(g: Node, k: Karte) -> void:
	if not Deko.cache.has("geroell"):
		Deko.cache["geroell"] = Deko._rock_mesh(1337, false)   # grob: viele kleine Steine (4.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = Spiel.fall * 613 + 11
	var xf := []
	var C := Karte.CELL
	var je := 2 if g.low_gfx else 4
	for cy in Karte.GH:
		for cx in Karte.GW:
			if not k.wall(cx, cy) or k.height(cx, cy) < 40:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nb: Vector2i = Vector2i(cx, cy) + d
				if k.wall(nb.x, nb.y) or rng.randf() < 0.35:
					continue
				for j in rng.randi_range(1, je):
					# am Fuß der Mauer, dicht an der Fläche, zur Seite gestreut
					var quer := rng.randf_range(0.05, 1.95)
					var tief := pow(rng.randf(), 2.0) * 1.1 + 0.05
					var x: float = (cx + 0.5) * C + d.x * (C * 0.5 + tief) + (0.0 if d.x != 0 else quer - C * 0.5)
					var z: float = (cy + 0.5) * C + d.y * (C * 0.5 + tief) + (0.0 if d.y != 0 else quer - C * 0.5)
					var gr := rng.randf_range(0.06, 0.2) * (1.6 if rng.randf() < 0.12 else 1.0)
					var b := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
					b = b.scaled(Vector3(gr, gr * rng.randf_range(0.45, 0.8), gr * rng.randf_range(0.8, 1.3)))
					xf.append(Transform3D(b, Vector3(x, hoehe(x, z) + gr * 0.1, z)))
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Deko.cache["geroell"]
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Deko.stone(g, "geroell", "sandstein", Color(0.74, 0.64, 0.52))   # dunkler (4.5): vorher leuchteten die Steine weiß
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("gelaende_fest", true)
	g.add_child(mi)

# ---------------------------------------------------------------- alles auf den Boden
# Nach dem Aufbau der Stunde (Welt, Orte, Leben): Jedes platzierte Ding wird um die Höhe an seiner Stelle angehoben.
# Gemessen wird in der Mitte und an vier Punkten ringsum; es gilt die tiefste Stelle, damit am Hang nichts schwebt
# (das Ding sinkt bergseitig ein wenig ein). Ganze Karten (Mauern, Friese: Ursprung bei 0, 0) und das Gelände selbst
# bleiben; MultiMeshes (Gras, Papyrus) werden Stück für Stück gesetzt.
static func auf_boden(g: Node) -> void:
	if not an:
		return
	_setzen(g, g)

static func _setzen(g: Node, eltern: Node) -> void:
	for c in eltern.get_children():
		if c is CanvasLayer or c is Control:
			continue
		if not c is Node3D:
			_setzen(g, c)
			continue
		if c.has_meta("gelaende_fest") or c is Camera3D or c is DirectionalLight3D or c is CharacterBody3D:
			continue
		var p: Vector3 = c.position
		if c is MultiMeshInstance3D and p == Vector3.ZERO:
			var mm: MultiMesh = c.multimesh
			if mm == null or mm.transform_format != MultiMesh.TRANSFORM_3D:
				continue
			for i in mm.instance_count:
				var t := mm.get_instance_transform(i)
				t.origin.y += boden_unter(t.origin.x, t.origin.z, 0.2)
				mm.set_instance_transform(i, t)
			continue
		if p.x == 0.0 and p.z == 0.0:
			continue
		var h := boden_unter(p.x, p.z, 0.7)
		if c is StaticBody3D:
			_strecken(c, h)
		else:
			c.position.y += h

# Ein Hindernis (Quader aus main.gd › _box) wird nicht verschoben, sondern nach oben oder unten verlängert: Es sperrt dann
# für Figuren auf dem Gelände wie für Strahlen über der alten Ebene (walkable, sees, Geschosse).
static func _strecken(b: StaticBody3D, h: float) -> void:
	if absf(h) < 0.01 or b.get_child_count() != 1:
		return
	var cs := b.get_child(0) as CollisionShape3D
	if cs == null or not cs.shape is BoxShape3D:
		return
	var bs: BoxShape3D = cs.shape
	var unten := b.position.y - bs.size.y * 0.5
	var oben := b.position.y + bs.size.y * 0.5
	unten = minf(unten, unten + h)
	oben = maxf(oben, oben + h)
	bs.size.y = oben - unten
	b.position.y = (oben + unten) * 0.5

# tiefste Stelle unter einem Ding mit Halbmesser r
static func boden_unter(x: float, z: float, r: float) -> float:
	var h := hoehe(x, z)
	for d in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		h = minf(h, hoehe(x + d.x, z + d.y))
	return h
