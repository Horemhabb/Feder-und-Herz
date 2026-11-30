class_name Fallen extends RefCounted
# Fallen der Nebengrüfte (4.6, Befund G1). Jede Falle sagt sich an wie ein Hieb der Hüter: rot am Boden, der sich
# füllt, dann schlägt sie zu. Wer weitergeht oder ausweicht, entkommt. Man sieht sie auch in Ruhe: Gitter, Platten,
# Düsen und Risse liegen sichtbar da, damit man sie lesen kann, bevor sie zuschlagen.
#   speer     Reihen von Speeren fahren nacheinander aus dem Boden (Fallenstrecke), immer im selben Takt
#   flamme    eine Düse in der Seitenwand speit Feuer quer über den Gang
#   pfeil     Druckplatte: ein Klicken, dann fliegen Pfeile quer über den Gang
#   einsturz  ein Riss im Boden: Wer darauftritt, über dem bricht die Decke ein (einmal)

const SPEER_TAKT := 3.4     # Sekunden je Umlauf einer Speerreihe
const SPEER_ANSAGE := 1.0
const SPEER_OBEN := 0.55
const FLAMME_TAKT := 4.2
const FLAMME_ANSAGE := 1.0
const FLAMME_DAUER := 1.2
const PFEIL_ANSAGE := 0.6
const EINSTURZ_ANSAGE := 1.1

var game: Node
var liste: Array = []       # {art, …, zustand}
var t := 0.0
var ruhe := 0.0             # nach einer Niederlage ruhen die Fallen kurz
var ausgeloest := 0         # für den Spieltest: so oft hat eine Falle zugeschlagen
var getroffen := 0          # so oft hat sie die Figur erwischt

func _init(g: Node, plan: Array) -> void:
	game = g
	for f in plan:
		var e: Dictionary = f.duplicate()
		e["pos"] = Welt.cell_pos(f.p)
		e["zyklus"] = -1
		match f.art:
			"speer":
				_speer_bauen(e)
			"flamme":
				_flamme_bauen(e)
			"pfeil":
				_pfeil_bauen(e)
			"einsturz":
				_einsturz_bauen(e)
		liste.append(e)

func schaden() -> float:
	return game.hero.max_hp * 0.16 + 4.0 * Spiel.fall

func anhalten() -> void:
	ruhe = 2.5
	for e in liste:
		if e.art == "pfeil":
			e["bis"] = -1.0

# ---------------------------------------------------------------- Aussehen
static func _mat(key: String, col: Color, emis := Color.BLACK, e := 0.0) -> StandardMaterial3D:
	return Deko.mat("falle_" + key, col, 0.7, emis, e, 0.4)

func _speer_bauen(e: Dictionary) -> void:
	var n := Node3D.new()
	game.add_child(n)
	n.global_position = e.pos
	var quer: Vector2 = e.quer
	var breite: float = e.breite * Karte.CELL
	n.rotation.y = atan2(quer.x, quer.y)   # lokale z-Achse quer über den Gang
	# Gitter am Boden: dunkler Streifen mit Löchern
	var gitter := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 0.03, breite - 0.2)
	gitter.mesh = bm
	gitter.material_override = _mat("gitter", Color(0.08, 0.07, 0.06))
	gitter.position.y = 0.035
	n.add_child(gitter)
	# Speere: unter dem Boden versteckt, fahren hoch
	var spitzen := Node3D.new()
	n.add_child(spitzen)
	spitzen.position.y = -1.3
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.06
	cm.height = 1.2
	cm.radial_segments = 5
	cm.rings = 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cm
	var anz := int(breite / 0.42)
	mm.instance_count = anz * 2
	for i in anz:
		for r in 2:
			var z := -breite / 2.0 + 0.25 + i * (breite - 0.5) / maxf(1.0, anz - 1)
			mm.set_instance_transform(i * 2 + r, Transform3D(Basis(), Vector3(-0.22 + r * 0.44, 0.6, z + r * 0.12)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat("speer", Color(0.55, 0.45, 0.3))
	spitzen.add_child(mmi)
	e["n"] = n
	e["spitzen"] = spitzen

func _flamme_bauen(e: Dictionary) -> void:
	var n := Node3D.new()
	game.add_child(n)
	n.global_position = e.pos
	var d: Vector2 = e.dir
	n.rotation.y = atan2(d.x, d.y)   # lokale z-Achse in den Gang
	var kopf := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.26
	cm.height = 0.45
	cm.radial_segments = 8
	kopf.mesh = cm
	kopf.rotation.x = PI / 2
	kopf.position = Vector3(0, 0.9, 0.15)
	var glut := _mat("duese", Color(0.4, 0.28, 0.14), Color(1.0, 0.4, 0.1), 0.0).duplicate()
	kopf.material_override = glut
	n.add_child(kopf)
	# Feuerstoß aus dem gemalten Glutbild (textures/fx), ohne Bild aus weichen Kugeln
	var menge := 18 if game.low_gfx else 40
	var feuer: CPUParticles3D = Zierwelt.teilchen("glut", menge, 0.55, 1.1, Color(1.8, 0.85, 0.3))
	if feuer == null:
		feuer = CPUParticles3D.new()
		feuer.amount = menge
		var qm := SphereMesh.new()
		qm.radius = 0.22
		qm.height = 0.44
		qm.radial_segments = 6
		qm.rings = 3
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.albedo_color = Color(2.2, 0.9, 0.25)
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		qm.material = fm
		feuer.mesh = qm
	feuer.emitting = false
	feuer.lifetime = 0.55
	feuer.direction = Vector3(0, 0, 1)
	feuer.spread = 10.0
	feuer.initial_velocity_min = 9.0
	feuer.initial_velocity_max = 11.5
	feuer.gravity = Vector3(0, 1.5, 0)
	feuer.scale_amount_min = 0.7
	feuer.scale_amount_max = 1.6
	feuer.local_coords = false
	feuer.position = Vector3(0, 0.9, 0.35)
	n.add_child(feuer)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 0.0
	l.omni_range = 7.0
	l.position = Vector3(0, 1.2, 2.5)
	n.add_child(l)
	game.lichter.append(l)
	e["n"] = n
	e["feuer"] = feuer
	e["glut"] = glut
	e["licht"] = l

func _pfeil_bauen(e: Dictionary) -> void:
	var n := Node3D.new()
	game.add_child(n)
	n.global_position = e.pos
	var platte := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.3, 0.05, 1.3)
	platte.mesh = bm
	platte.material_override = _mat("platte", Color(0.28, 0.24, 0.2))
	platte.position.y = 0.03
	n.add_child(platte)
	var zeichen := Zierwelt.bodenzeichen(n, Vector3(0, 0.02, 0), 0.5, "sonne", Color(0.9, 0.7, 0.4), 0.35, 0.0)
	if zeichen == null:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.32
		tm.outer_radius = 0.4
		ring.mesh = tm
		ring.material_override = _mat("platte_ring", Color(0.6, 0.45, 0.25))
		ring.position.y = 0.06
		n.add_child(ring)
	e["n"] = n
	e["platte"] = platte
	e["bis"] = -1.0
	e["sperre"] = 0.0

func _einsturz_bauen(e: Dictionary) -> void:
	var n := Node3D.new()
	game.add_child(n)
	n.global_position = e.pos
	# Risse: dunkle, gezackte Linien im Boden
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(e.pos.x * 31 + e.pos.z * 17)
	var r: float = e.r * Karte.CELL * 0.5
	for k in 7:
		var a := TAU * k / 7.0 + rng.randf_range(-0.3, 0.3)
		var p := Vector3.ZERO
		for s in 3:
			var q := p + Vector3(cos(a), 0, sin(a)) * r / 3.0
			a += rng.randf_range(-0.5, 0.5)
			var side := Vector3(-(q - p).z, 0, (q - p).x).normalized() * (0.05 - s * 0.012)
			Deko._quad(st, p - side + Vector3(0, 0.04, 0), q - side * 0.5 + Vector3(0, 0.04, 0), q + side * 0.5 + Vector3(0, 0.04, 0), p + side + Vector3(0, 0.04, 0))
			p = q
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat("riss", Color(0.02, 0.015, 0.012))
	n.add_child(mi)
	e["n"] = n
	e["fertig"] = false
	e["bis"] = -1.0

# ---------------------------------------------------------------- Ablauf
func takt(delta: float) -> void:
	t += delta
	ruhe = maxf(0.0, ruhe - delta)
	var h: Hero = game.hero
	var hp: Vector3 = h.global_position
	for e in liste:
		match e.art:
			"speer":
				_speer(e, hp)
			"flamme":
				_flamme(e, hp, delta)
			"pfeil":
				_pfeil(e, hp)
			"einsturz":
				_einsturz(e, hp)

func _nah(e: Dictionary, hp: Vector3, r: float) -> bool:
	return Vector2(hp.x - e.pos.x, hp.z - e.pos.z).length() < r

# Abstand der Figur zu einem Streifen: entlang (Länge) und quer dazu (Breite), in der Ebene
func _im_streifen(hp: Vector3, mitte: Vector3, achse: Vector2, laenge: float, breite: float) -> bool:
	var d := Vector2(hp.x - mitte.x, hp.z - mitte.z)
	var a := achse.normalized()
	var entlang := absf(d.dot(a))
	var quer := absf(d.dot(Vector2(-a.y, a.x)))
	return entlang <= laenge / 2.0 and quer <= breite / 2.0

func _speer(e: Dictionary, hp: Vector3) -> void:
	var p: float = fmod(t + e.phase, SPEER_TAKT)
	var zyklus := int((t + e.phase) / SPEER_TAKT)
	var aktiv := _nah(e, hp, 22.0) and ruhe <= 0.0
	var quer: Vector2 = e.quer
	var breite: float = e.breite * Karte.CELL
	if p < SPEER_ANSAGE:
		if aktiv and e.zyklus != zyklus:
			e.zyklus = zyklus
			game.stripe_fx(e.pos - Vector3(quer.x, 0, quer.y) * breite / 2.0, Vector3(quer.x, 0, quer.y), breite, 1.2, SPEER_ANSAGE - p)
			e["traf"] = false
		e.spitzen.position.y = lerpf(-1.3, -0.95, p / SPEER_ANSAGE)
	elif p < SPEER_ANSAGE + SPEER_OBEN:
		e.spitzen.position.y = move_toward(e.spitzen.position.y, 0.0, 0.35)
		if aktiv and not e.get("traf", true):
			e.traf = true
			ausgeloest += 1
			game.sfx.play_at("klinge1" if game.sfx._stream("klinge1") else "hit1", e.pos, 0.12, -4.0)
			if _im_streifen(hp, e.pos, quer, breite, 1.25) and not game.hero.dead:
				getroffen += 1
				game.hero.hurt(schaden(), e.pos)
	else:
		e.spitzen.position.y = move_toward(e.spitzen.position.y, -1.3, 0.08)

func _flamme(e: Dictionary, hp: Vector3, delta: float) -> void:
	var p: float = fmod(t, FLAMME_TAKT)
	var zyklus := int(t / FLAMME_TAKT)
	var aktiv := _nah(e, hp, 22.0) and ruhe <= 0.0
	var d: Vector2 = e.dir
	var lg: float = e.laenge * Karte.CELL
	var mitte: Vector3 = e.pos + Vector3(d.x, 0, d.y) * lg / 2.0
	if p < FLAMME_ANSAGE:
		e.feuer.emitting = false
		e.licht.light_energy = 0.0
		(e.glut as StandardMaterial3D).emission_enabled = true
		(e.glut as StandardMaterial3D).emission_energy_multiplier = p / FLAMME_ANSAGE * 3.0
		if aktiv and e.zyklus != zyklus:
			e.zyklus = zyklus
			e["tick"] = 0.0
			game.stripe_fx(e.pos, Vector3(d.x, 0, d.y), lg, 1.6, FLAMME_ANSAGE - p)
			game.sfx.play_at("ev_flamme" if game.sfx._stream("ev_flamme") else "feuer_an", e.pos, 0.1, -6.0)
	elif p < FLAMME_ANSAGE + FLAMME_DAUER:
		if not e.feuer.emitting:
			ausgeloest += 1
		e.feuer.emitting = true
		e.licht.light_energy = 2.6
		e.tick = float(e.get("tick", 0.0)) - delta
		if aktiv and e.tick <= 0.0 and _im_streifen(hp, mitte, d, lg, 1.7) and not game.hero.dead:
			e.tick = 0.4
			getroffen += 1
			game.hero.hurt(schaden() * 0.55, e.pos)
	else:
		e.feuer.emitting = false
		e.licht.light_energy = move_toward(e.licht.light_energy, 0.0, delta * 6.0)
		(e.glut as StandardMaterial3D).emission_energy_multiplier = move_toward((e.glut as StandardMaterial3D).emission_energy_multiplier, 0.0, delta * 3.0)

func _pfeil(e: Dictionary, hp: Vector3) -> void:
	var d: Vector2 = e.dir
	var breite: float = e.breite * Karte.CELL
	if e.bis < 0.0:
		if ruhe <= 0.0 and t >= e.sperre and _nah(e, hp, 0.85):
			# Klick: die Platte sinkt, der Streifen quer über den Gang glüht auf
			e.bis = t + PFEIL_ANSAGE
			e.platte.position.y = -0.01
			game.sfx.play_at("knopf" if game.sfx._stream("knopf") else "ui", e.pos, 0.05)
			game.stripe_fx(e.pos - Vector3(d.x, 0, d.y) * (breite / 2.0 + 0.4), Vector3(d.x, 0, d.y), breite + 0.8, 1.4, PFEIL_ANSAGE)
		return
	if t >= e.bis:
		e.bis = -1.0
		e.sperre = t + 2.0
		e.platte.position.y = 0.03
		ausgeloest += 1
		_pfeile_fliegen(e)
		if _im_streifen(hp, e.pos, d, breite + 0.8, 1.4) and not game.hero.dead:
			getroffen += 1
			game.hero.hurt(schaden(), e.pos - Vector3(d.x, 0, d.y) * 3.0)

func _pfeile_fliegen(e: Dictionary) -> void:
	var d: Vector2 = e.dir
	var breite: float = e.breite * Karte.CELL
	var von: Vector3 = e.pos - Vector3(d.x, 0, d.y) * (breite / 2.0 + 0.3)
	var nach: Vector3 = e.pos + Vector3(d.x, 0, d.y) * (breite / 2.0 + 0.3)
	for i in 3:
		var pf := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.04, 0.04, 0.7)
		pf.mesh = bm
		pf.material_override = _mat("pfeil", Color(0.5, 0.4, 0.25))
		game.add_child(pf)
		var off := Vector3(-d.y, 0, d.x) * (i - 1) * 0.35 + Vector3(0, 0.8 + i * 0.25, 0)
		pf.global_position = von + off
		pf.look_at(nach + off + Vector3(0.001, 0, 0), Vector3.UP)
		var tw := pf.create_tween()
		tw.tween_property(pf, "global_position", nach + off, 0.16)
		tw.tween_callback(pf.queue_free)
	game.sfx.play_at("bolzen1" if game.sfx._stream("bolzen1") else "bolt", e.pos, 0.1)

func _einsturz(e: Dictionary, hp: Vector3) -> void:
	if e.fertig:
		return
	var r: float = e.r * Karte.CELL * 0.5
	if e.bis < 0.0:
		if _nah(e, hp, r * 0.8) and ruhe <= 0.0:
			e.bis = t + EINSTURZ_ANSAGE
			game.warn_fx(e.pos, r, EINSTURZ_ANSAGE)
			game.sfx.play_at("ev_stein" if game.sfx._stream("ev_stein") else "hit1", e.pos, 0.1)
			Wirkung.staub(game, e.pos + Vector3(0, 3.0, 0), 1.4)
			game.shake = maxf(game.shake, 0.2)
		return
	if t >= e.bis:
		e.fertig = true
		ausgeloest += 1
		game.shake = maxf(game.shake, 0.5)
		game.sfx.play_at("koerper_fall1" if game.sfx._stream("koerper_fall1") else "hit2", e.pos, 0.1)
		Wirkung.staub(game, e.pos, 1.8)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(e.pos.x * 7 + e.pos.z * 13)
		for i in 4:
			var a := TAU * i / 4.0 + rng.randf()
			Deko.fels(game, e.pos + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.4, r * 0.8), rng.randf_range(0.25, 0.5), Color(0.7, 0.64, 0.58))
		if _nah(e, hp, r) and not game.hero.dead:
			getroffen += 1
			game.hero.hurt(schaden() * 1.2, e.pos)
		# der Lärm weckt, wer in der Nähe schläft
		for f in game.live_foes():
			if f.state == Foe.St.SLEEP and f.global_position.distance_to(e.pos) < 14.0:
				game.wake_pack(f.pack)
				break
