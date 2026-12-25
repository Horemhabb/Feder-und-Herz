class_name Bauwerk extends RefCounted
# Was in einer Nebengruft steht und was man darin tut (4.6, Befund G1; Bau und Ablauf in gruft.gd):
# die Treppe nach oben, Türen, die aufgehen (Holz, Siegel mit Hebel, das Tor des Kleinhüters), Sarkophage (Beute
# oder ein Erwachter), Feuerschalen, die man entzündet und die dann brennen, ein Schrein mit einer Wahl, eine
# brüchige Mauer mit einem Versteck, Krüge, die zerspringen, Wasser in der überfluteten Kammer, die Krüge mit den
# Herzen von Sandtor und der Schacht zurück ans Licht.

const C := Karte.CELL

static func _p(v: Vector2) -> Vector3:
	return Welt.cell_pos(v)

static func _stein(g: Node, art: String, tint := Color(0.85, 0.8, 0.74)) -> StandardMaterial3D:
	return Deko.stone(g, "gruft_" + art, Welt.LOOK.get(g.karte.kind, Welt.LOOK.tomb).wall, tint)

static func _label(n: Node3D, text: String, y: float, col := Color(0.85, 0.78, 0.62)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 38
	l.outline_size = 10
	l.pixel_size = 0.0055
	l.modulate = col
	l.position = Vector3(0, y, 0)
	l.visible = false
	Zierwelt.vorn(l)
	n.add_child(l)
	return l

static func bauen(gr: Gruft, k: Karte) -> void:
	var g: Node = gr.game
	var plan: Dictionary = k.plan
	gr.treppe = _treppe(g, plan.treppe)
	for td in plan.tueren:
		gr.tueren.append(_tuer(g, td))
	if plan.has("hebel"):
		gr.hebel = _hebel(g, plan.hebel)
	if plan.has("schrein"):
		gr.schrein = _schrein(g, plan.schrein)
	if plan.has("bruch"):
		gr.bruch = _bruch(g, plan.bruch)
	for s in plan.sarg:
		gr.saerge.append(_sarg(g, s, gr.samen))
	for ni in plan.nischen:
		if not ni.schlaefer:
			_kruege_klein(g, _p(ni.p), atan2(ni.dir.x, ni.dir.y))
	for p in plan.schalen:
		gr.schalen.append(_schale(g, _p(p)))
	for r in plan.wasser:
		_wasser(g, r)
	# ein paar Krüge in den Ecken der Halle und der Kammer, die zerspringen
	for r in plan.raeume:
		if r.rolle in ["halle", "kammer", "schatz"]:
			for ecke in [Vector2(r.x + r.w - 0.7, r.y + 0.7), Vector2(r.x + 0.7, r.y + r.h - 0.7)]:
				if not g.astar.is_point_solid(Vector2i(int(ecke.x), int(ecke.y))):
					_kruege_klein(g, _p(ecke), randf() * TAU)
	# Schatz: Prunktruhe, ein gewebter Teppich darunter, der goldene Skarabäus am Boden
	var sp := _p(plan.schatz)
	g._chest(sp, 2)
	gr.schatz = {"truhe": g.chests[-1], "extra": false}
	Zierwelt.bodenzeichen(g, sp, 2.4, "skarabaeus", Color(1.0, 0.82, 0.45), 0.35, 0.02)
	var gl := OmniLight3D.new()
	gl.light_color = Color(1.0, 0.78, 0.4)
	gl.light_energy = 1.2
	gl.omni_range = 5.0
	g.add_child(gl)
	gl.global_position = sp + Vector3(0, 1.6, 0)
	# Kammer des Kleinhüters: Krüge mit Namen aus Sandtor, der Name des Toten an der Wand, das Zeichen am Boden
	gr.kruege = _kruege(g, plan.kruege, gr.verstorbener)
	Zierwelt.bodenzeichen(g, _p(plan.hueter), 4.0, "waage", Color(1.0, 0.5, 0.35), 0.3, 0.015, true)
	gr.schacht = {"pos": _p(plan.schacht), "offen": false}
	gr.fallen = Fallen.new(g, plan.fallen)

# ---------------------------------------------------------------- Treppe nach oben (am Anfang)
static func _treppe(g: Node, td: Dictionary) -> Dictionary:
	var d: Vector2 = td.dir
	var n := Node3D.new()
	g.add_child(n)
	n.global_position = _p(td.p)
	n.rotation.y = atan2(d.x, d.y)   # lokale z-Achse zur Mauer hin
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stufen := 6
	for i in stufen:
		var z0 := -0.9 + i * 0.48
		var hoch := 0.32 * (i + 1)
		Deko.box(st, Vector3(2.5, hoch, 0.48), Vector3(0, 0, z0 + 0.24))
	Deko.box(st, Vector3(0.35, 2.4, 3.0), Vector3(-1.38, 0, 0.55))
	Deko.box(st, Vector3(0.35, 2.4, 3.0), Vector3(1.38, 0, 0.55))
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _stein(g, "treppe", Color(0.78, 0.72, 0.66))
	n.add_child(mi)
	# oben das Licht, aus dem man gekommen ist
	var schlund := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.3, 1.8)
	schlund.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.02, 0.025, 0.04)
	schlund.material_override = sm
	schlund.position = Vector3(0, 2.8, 1.98)
	schlund.rotation.y = PI
	n.add_child(schlund)
	var l := OmniLight3D.new()
	l.light_color = Color(0.55, 0.68, 1.0)
	l.light_energy = 1.4
	l.omni_range = 6.0
	l.position = Vector3(0, 3.2, 1.2)
	n.add_child(l)
	g.stimmung.append(Stimmung.lichtstrahl(n, Vector3(0, 0, 1.0), 5.0, 1.8, Color(0.6, 0.72, 1.0), 0.22, -0.35))
	var body: StaticBody3D = g._box(n.global_position + Vector3(d.x, 0, d.y) * 0.55, Vector3(2.9, 2.0, 2.9), atan2(d.x, d.y))
	body.collision_layer = 1
	g.mark_solid(n.global_position + Vector3(d.x, 0, d.y) * 0.8, Vector3(2.4, 2.0, 2.0), 0.0)
	_label(n, "Treppe hinauf", 3.2, Color(0.75, 0.82, 1.0))
	return {"n": n}

# ---------------------------------------------------------------- Türen
static func _tuer(g: Node, td: Dictionary) -> Dictionary:
	var n := Node3D.new()
	g.add_child(n)
	var pos := _p(td.p)
	n.global_position = pos
	var breite: float = td.zellen.size() * C
	# Gang entlang x: die Tür steht quer, ihre Fläche zeigt nach x
	n.rotation.y = PI / 2 if td.achse == 0 else 0.0
	var fluegel := []
	var platte: MeshInstance3D = null
	var holz := Deko.tex_mat("holz", "p02_holz", 1.3)
	var bronze := Deko.mat("bronze", Color(0.45, 0.3, 0.14), 0.5, Color.BLACK, 0.0, 0.7)
	# Sturz über der Tür
	var sturz := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(breite + 0.6, 0.5, 0.7)
	sturz.mesh = sb
	sturz.material_override = _stein(g, "sturz")
	sturz.position = Vector3(0, 3.05, 0)
	n.add_child(sturz)
	match td.art:
		"holz":
			for s in [-1.0, 1.0]:
				var angel := Node3D.new()
				angel.position = Vector3(s * breite / 2.0, 0, 0)
				n.add_child(angel)
				var bl := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(breite / 2.0 - 0.05, 2.8, 0.14)
				bl.mesh = bm
				bl.material_override = holz
				bl.position = Vector3(-s * breite / 4.0, 1.4, 0)
				angel.add_child(bl)
				for y in [0.6, 2.2]:
					var band := MeshInstance3D.new()
					var bb := BoxMesh.new()
					bb.size = Vector3(breite / 2.0 - 0.1, 0.12, 0.18)
					band.mesh = bb
					band.material_override = bronze
					band.position = Vector3(-s * breite / 4.0, y, 0)
					angel.add_child(band)
				fluegel.append([angel, s])
		"siegel", "hueter":
			platte = MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(breite, 3.0, 0.45)
			platte.mesh = pm
			platte.material_override = _stein(g, "siegel" if td.art == "siegel" else "tor", Color(0.6, 0.55, 0.52) if td.art == "siegel" else Color(0.45, 0.4, 0.42))
			platte.position = Vector3(0, 1.5, 0)
			n.add_child(platte)
			# Siegel: eine goldene Scheibe mit dem Auge; Tor: glühende Fugen
			var zeichen := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.42 if td.art == "siegel" else 0.6
			cm.bottom_radius = cm.top_radius
			cm.height = 0.06
			cm.radial_segments = 16
			zeichen.mesh = cm
			var zm := StandardMaterial3D.new()
			zm.albedo_color = Color(0.9, 0.68, 0.3) if td.art == "siegel" else Color(0.5, 0.15, 0.1)
			zm.metallic = 0.7
			zm.roughness = 0.35
			zm.emission_enabled = true
			zm.emission = Color(1.0, 0.7, 0.3) if td.art == "siegel" else Color(1.0, 0.3, 0.15)
			zm.emission_energy_multiplier = 0.8
			zeichen.material_override = zm
			zeichen.rotation.x = PI / 2
			for sz in [-0.25, 0.25]:
				var z2: MeshInstance3D = zeichen.duplicate()
				z2.position = Vector3(0, 0.1, sz)
				platte.add_child(z2)
	var body: StaticBody3D = g._box(pos, Vector3(breite, 3.0, 0.5) if td.achse == 1 else Vector3(0.5, 3.0, breite))
	for z in td.zellen:
		g.astar.set_point_solid(z, true)
	var lab := _label(n, {"holz": "Tür", "siegel": "Versiegelte Tür", "hueter": "Tor"}[td.art], 3.7)
	return {"art": td.art, "zellen": td.zellen, "pos": pos, "n": n, "body": body, "offen": false, "fluegel": fluegel, "platte": platte, "label": lab, "gesagt": false}

static func tuer_oeffnen(g: Node, d: Dictionary) -> void:
	if d.offen:
		return
	d.offen = true
	d.label.visible = false
	if is_instance_valid(d.body):
		d.body.queue_free()
	for z in d.zellen:
		g.astar.set_point_solid(z, false)
	var tw: Tween = g.create_tween()
	match d.art:
		"holz":
			g.sfx.play_at("fenster_auf" if g.sfx._stream("fenster_auf") else "truhe", d.pos, 0.1)
			for f in d.fluegel:
				tw.parallel().tween_property(f[0], "rotation:y", f[1] * 1.75, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_:
			g.sfx.play_at("tor_auf" if g.sfx._stream("tor_auf") else "gate", d.pos, 0.05)
			g.shake = maxf(g.shake, 0.3)
			Wirkung.staub(g, d.pos, 1.5)
			var ziel := -3.3 if d.art == "siegel" else 4.2
			tw.tween_property(d.platte, "position:y", ziel, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# ---------------------------------------------------------------- Hebel
static func _hebel(g: Node, hd: Dictionary) -> Dictionary:
	var n := Node3D.new()
	g.add_child(n)
	n.global_position = _p(hd.p)
	n.rotation.y = atan2(hd.dir.x, hd.dir.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Deko.box(st, Vector3(1.0, 0.5, 0.6), Vector3(0, 0, 0.3))
	Deko.box(st, Vector3(0.7, 1.2, 0.3), Vector3(0, 0.5, 0.55))
	st.generate_normals()
	var sock := MeshInstance3D.new()
	sock.mesh = st.commit()
	sock.material_override = _stein(g, "hebel", Color(0.7, 0.66, 0.6))
	n.add_child(sock)
	var arm := Node3D.new()
	arm.position = Vector3(0, 1.1, 0.35)
	arm.rotation.x = -0.7
	n.add_child(arm)
	var stab := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.06
	cm.height = 1.0
	stab.mesh = cm
	stab.material_override = Deko.mat("bronze", Color(0.45, 0.3, 0.14), 0.5, Color.BLACK, 0.0, 0.7)
	stab.position = Vector3(0, 0.5, 0)
	arm.add_child(stab)
	var knauf := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 0.12
	km.height = 0.24
	knauf.mesh = km
	knauf.material_override = Deko.mat("hebel_knauf", Color(0.9, 0.6, 0.2), 0.4, Color(1.0, 0.6, 0.2), 1.2)
	knauf.position = Vector3(0, 1.0, 0)
	arm.add_child(knauf)
	var body: StaticBody3D = g._box(n.global_position, Vector3(1.0, 1.2, 1.0))
	body.collision_layer = 32
	g.mark_solid(n.global_position, Vector3(1.0, 1.2, 1.0), 0.0)
	var l := _label(n, "Hebel", 2.4)
	return {"n": n, "arm": arm, "pos": n.global_position, "gezogen": false, "label": l}

static func hebel_ziehen(gr: Gruft) -> void:
	var g: Node = gr.game
	var h: Dictionary = gr.hebel
	h.gezogen = true
	h.label.visible = false
	var tw: Tween = g.create_tween()
	tw.tween_property(h.arm, "rotation:x", 0.7, 0.35).set_trans(Tween.TRANS_BACK)
	g.sfx.play_at("knopf" if g.sfx._stream("knopf") else "ui", h.pos, 0.05)
	g.hud.toast("Irgendwo schabt Stein über Stein. Das Siegel ist gelöst.", 3.0)
	for d in gr.tueren:
		if d.art == "siegel":
			g.get_tree().create_timer(0.8).timeout.connect(func(): tuer_oeffnen(g, d))

# ---------------------------------------------------------------- Schrein mit einer Wahl
static func _schrein(g: Node, sd: Dictionary) -> Dictionary:
	var pos := _p(sd.p)
	var vis: Dictionary = Deko.schrein(g, pos, Color(1.0, 0.36, 0.25))
	var body: StaticBody3D = g._box(pos, Vector3(1.6, 2.0, 1.6))
	body.collision_layer = 1
	g.mark_solid(pos, Vector3(1.6, 2.0, 1.6), 0.0)
	var l := _label(vis.n, "Schrein der Sachmet", 3.0, Color(1.0, 0.6, 0.45))
	return {"pos": pos, "vis": vis, "done": false, "gefragt": false, "label": l}

static func schrein_fragen(gr: Gruft) -> void:
	var g: Node = gr.game
	g.get_tree().paused = true
	g.sfx.play("ui")
	g.hud.show_dialog("SCHREIN", "Sachmet, Herrin des Gemetzels", "eine Wahl",
		["Unter ihrem Bild steht, in roter Farbe: Wer meine Kraft nimmt, den jagen die Toten.",
		"Nimmst du sie, schlägst du eine Weile härter zu. Aber was in dieser Gruft noch steht, wird stärker, und der Schatz am Ende reicher."], [
		["Ihre Kraft nehmen (Segen und Fluch)", func():
			g.get_tree().paused = false
			schrein_nehmen(gr)],
		["Vorbeigehen", func(): g.get_tree().paused = false]])

static func schrein_nehmen(gr: Gruft) -> void:
	var g: Node = gr.game
	var s: Dictionary = gr.schrein
	if s.done:
		return   # schon genommen (doppelter Druck)
	s.done = true
	gr.fluch = true
	s.vis.glow.emission_energy_multiplier = 0.2
	s.vis.light.light_energy = 0.3
	g.orte.buffs["sachmet"] = 120.0
	Spiel.segen["sachmet"] = true
	Spiel.calc()
	g.hero.apply_stats()
	for f in g.live_foes():
		f.max_hp *= 1.35
		f.hp *= 1.35
		f.dmg *= 1.25
	g.sfx.play("segen", 0.05)
	g.ring_fx(s.pos, 3.0, Color(1.0, 0.3, 0.2))
	g.hud.banner("Schaden +30 %. Die Toten der Gruft sind stärker, der Schatz ist reicher.", "SEGEN UND FLUCH: SACHMET", 4.5)
	g.orte.dirty = true

# ---------------------------------------------------------------- Brüchige Mauer
static func _bruch(g: Node, bd: Dictionary) -> Dictionary:
	var wz: Vector2i = bd.wand
	var pos := Vector3((wz.x + 0.5) * C, 0, (wz.y + 0.5) * C)
	var mat: StandardMaterial3D = g.surf(Welt.LOOK.get(g.karte.kind, Welt.LOOK.tomb).wall)
	var n := MeshInstance3D.new()
	n.mesh = g._block_mesh(Vector3(C, 3.6, C), mat, 0.5)
	g.add_child(n)
	n.global_position = pos
	# Risse auf der Seite zum Raum: dunkle Zacken
	var d: Vector2 = bd.dir
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vorn := Vector3(-d.x, 0, -d.y) * (C / 2.0 + 0.02)
	var seite := Vector3(-d.y, 0, d.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = wz.x * 97 + wz.y
	for k in 5:
		var a := vorn + seite * rng.randf_range(-0.6, 0.6) + Vector3(0, rng.randf_range(0.4, 2.8), 0)
		for s in 3:
			var b := a + seite * rng.randf_range(-0.35, 0.35) + Vector3(0, rng.randf_range(-0.45, 0.45), 0)
			var dick := Vector3(0, 0.035, 0) + seite * 0.02
			Deko._quad(st, a - dick, b - dick, b + dick, a + dick)
			a = b
	st.generate_normals()
	var risse := MeshInstance3D.new()
	risse.mesh = st.commit()
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(0.03, 0.02, 0.015)
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	risse.material_override = rm
	n.add_child(risse)
	var body: StaticBody3D = g._box(pos, Vector3(C, 3.6, C))
	body.collision_layer = 1
	g.astar.set_point_solid(wz, true)
	var br := {"n": n, "body": body, "sub": wz, "pos": pos}
	g.breakables.append(br)
	var l := _label(n, "brüchige Mauer", 4.0, Color(0.8, 0.72, 0.6))
	return {"br": br, "label": l, "pos": pos, "versteck": _p(bd.versteck), "offen": false}

# ---------------------------------------------------------------- Sarkophage
static func _sarg(g: Node, sd: Dictionary, samen: int) -> Dictionary:
	var pos := _p(sd.p)
	var n := Node3D.new()
	g.add_child(n)
	n.global_position = pos
	n.rotation.y = sd.rot
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Deko.box(st, Vector3(1.0, 0.72, 2.1), Vector3.ZERO)
	st.generate_normals()
	var body_mi := MeshInstance3D.new()
	body_mi.mesh = st.commit()
	body_mi.material_override = Deko.stone(g, "dunkel", "granit", Color(0.8, 0.8, 0.9))
	n.add_child(body_mi)
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.72, 0)
	n.add_child(lid)
	var ls := SurfaceTool.new()
	ls.begin(Mesh.PRIMITIVE_TRIANGLES)
	Deko.taper(ls, Vector2(1.1, 2.2), Vector2(0.78, 1.9), 0.26)
	ls.generate_normals()
	var lmi := MeshInstance3D.new()
	lmi.mesh = ls.commit()
	lmi.material_override = Deko.stone(g, "dunkel", "granit", Color(0.8, 0.8, 0.9))
	lid.add_child(lmi)
	for z in [0.5, -0.5]:
		var band := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 0.06, 0.26)
		band.mesh = bm
		band.material_override = Deko.gold()
		band.position = Vector3(0, 0.27, z)
		lid.add_child(band)
	var body: StaticBody3D = g._box(pos, Vector3(1.1, 1.0, 2.2), sd.rot)
	body.collision_layer = 32
	g.mark_solid(pos, Vector3(1.1, 1.0, 1.1), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = samen + int(pos.x * 13 + pos.z * 7)
	var erwacht := rng.randf() < 0.4
	var l := _label(n, "Sarkophag", 2.0)
	return {"pos": pos, "n": n, "lid": lid, "offen": false, "erwacht": erwacht, "label": l, "rot": sd.rot}

static func sarg_oeffnen(gr: Gruft, s: Dictionary) -> void:
	var g: Node = gr.game
	s.offen = true
	s.label.visible = false
	var tw: Tween = g.create_tween()
	tw.tween_property(s.lid, "position", Vector3(0.75, 0.38, 0.2), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s.lid, "rotation:z", -0.45, 0.7)
	g.sfx.play_at("ev_stein" if g.sfx._stream("ev_stein") else "truhe", s.pos, 0.1)
	Wirkung.staub(g, s.pos + Vector3(0, 0.8, 0), 1.0)
	var n := Spiel.fall
	if s.erwacht:
		# ein Erwachter steigt heraus
		var f: Foe = g._spawn("guard", s.pos + Vector3(cos(s.rot), 0, -sin(s.rot)) * 1.6, 230, "", g.hdef)
		f.wake(0.5)
		g.float_text(s.pos + Vector3(0, 1.6, 0), "Ein Erwachter", Color(1.0, 0.5, 0.35), 1.3)
		g.sfx.play_at("skel_wake" if g.sfx._stream("skel_wake") else "hit1", s.pos, 0.1)
	else:
		g.drop("shard", s.pos, (6 + 3 * n) * g._shard_mul())
		if randf() < 0.3:
			g.drop_item(s.pos, Beuteplan.teil(n, 1))
		if randf() < 0.3:
			g.drop("blood", s.pos)
		g.drop("mat", s.pos, 1, "staub")

# ---------------------------------------------------------------- Feuerschalen
static func _schale(g: Node, pos: Vector3) -> Dictionary:
	var vis: Dictionary = Deko.feuerschale(g, pos)
	var body: StaticBody3D = g._box(pos, Vector3(1.0, 1.3, 1.0))
	body.collision_layer = 32
	g.mark_solid(pos, Vector3(1.0, 1.3, 1.0), 0.0)
	return {"pos": pos, "vis": vis, "an": false}

static func schale_entzuenden(gr: Gruft, s: Dictionary) -> void:
	var g: Node = gr.game
	s.an = true
	Deko.entzuenden(g, s.vis)
	g.sfx.play_at("feuer_an" if g.sfx._stream("feuer_an") else "ui", s.pos, 0.05)
	g.karte_ui.reveal_around(s.pos, 8)
	g.hero.hp = minf(g.hero.max_hp, g.hero.hp + g.hero.max_hp * 0.15)
	g.float_text(s.pos + Vector3(0, 1.8, 0), "Feuer", Color(1.0, 0.7, 0.35), 1.2)

# ---------------------------------------------------------------- Krüge, die zerspringen
static func _kruege_klein(g: Node, pos: Vector3, rot: float) -> void:
	var n: MeshInstance3D = Deko.requisit(g, ["amphore", "kruege"].pick_random(), pos, rot)
	var body: StaticBody3D = g._box(pos, Vector3(0.8, 1.0, 0.8))
	body.collision_layer = 32
	g.astar.set_point_solid(g._sub(pos), true)
	g.breakables.append({"n": n, "body": body, "sub": g._sub(pos), "pos": pos})

# ---------------------------------------------------------------- Wasser (überflutete Kammer)
static func _wasser(g: Node, r: Rect2) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r.size.x * C, r.size.y * C)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.04, 0.1, 0.11, 0.72)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.4
	m.roughness = 0.06
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	mi.global_position = Vector3((r.position.x + r.size.x / 2.0) * C, 0.16, (r.position.y + r.size.y / 2.0) * C)

# ---------------------------------------------------------------- Krüge mit den Herzen von Sandtor
static func _kruege(g: Node, punkte: Array, toter: String) -> Dictionary:
	var vis := []
	var namen := []
	for p in punkte:
		var pos := _p(p)
		var k: Dictionary = Deko.krug(g, pos)
		vis.append(k)
		namen.append(Worte.zieh("krug_name"))
		var body: StaticBody3D = g._box(pos, Vector3(0.8, 1.2, 0.8))
		body.collision_layer = 32
		g.mark_solid(pos, Vector3(0.8, 1.2, 0.8), 0.0)
	var mitte := _p(punkte[1])
	var inschrift := Label3D.new()
	inschrift.text = "Hier ruht %s.\nSein Name steht noch an der Wand." % toter
	inschrift.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	inschrift.font_size = 34
	inschrift.outline_size = 8
	inschrift.pixel_size = 0.0055
	inschrift.modulate = Color(0.95, 0.78, 0.45)
	inschrift.position = mitte + Vector3(0, 3.0, 0)
	inschrift.visible = false
	Zierwelt.vorn(inschrift)
	g.add_child(inschrift)
	return {"vis": vis, "namen": namen, "pos": mitte, "done": false, "gefragt": false, "inschrift": inschrift}

static func kruege_fragen(gr: Gruft) -> void:
	var g: Node = gr.game
	var k: Dictionary = gr.kruege
	g.get_tree().paused = true
	g.sfx.play("ui")
	g.hud.show_dialog("SEELENKRÜGE", "Herzen von Sandtor", "hinter " + Gruft.KLEINHUETER[gr.kh_art()].mit,
		["Hier unten, wo niemand sucht, hat jemand Krüge abgestellt. Auf den Siegeln stehen Namen aus Sandtor: %s." % ", ".join(k.namen),
		"In jedem schlägt es, leise. Einer der Namen ist dir bekannt, du weißt nur nicht mehr, woher."], [
		["Alle Siegel lösen und die Herzen freilassen", func():
			g.get_tree().paused = false
			kruege_entscheiden(gr, true)],
		["Die Krüge aufbrechen und plündern", func():
			g.get_tree().paused = false
			kruege_entscheiden(gr, false)],
		["Stehen lassen", func(): g.get_tree().paused = false]])

static func kruege_entscheiden(gr: Gruft, frei: bool) -> void:
	var g: Node = gr.game
	var k: Dictionary = gr.kruege
	if k.done:
		return   # schon entschieden (doppelter Druck)
	k.done = true
	for v in k.vis:
		v.light.light_energy = 0.0
		v.glow.emission_energy_multiplier = 0.0
		v.lid.visible = false
		if not frei:
			v.body.visible = false
	var n := Spiel.fall
	if frei:
		g.orte._weigh(6.0)
		for v in k.vis:
			g.orte._soul(v.n.global_position)
		g.sfx.play_at("herz_frei", k.pos, 0.1)
		g.float_text(k.pos + Vector3(0, 1.4, 0), "Sie fliegen heim", Color(0.56, 0.89, 0.88), 1.5)
		if Spiel.xp_gain(Daten.xp_need(Spiel.lvl) * 0.2):
			g._level_up()
		g.orte.ba("gruft_frei", "Drei Namen weniger in seinem Verzeichnis. Hast du gesehen, wie schnell sie waren?")
	else:
		g.orte._weigh(-7.0)
		g.sfx.play_at("krug_bricht", k.pos, 0.1)
		g.shake = maxf(g.shake, 0.3)
		g.drop("shard", k.pos, (24 + 8 * n) * g._shard_mul())
		g.drop("mat", k.pos, 2, "staub")
		g.orte.ba("gruft_raub", "Das waren Leute aus Sandtor. Ich sag's nur.")
	gr._quest("Die Krüge sind %s. Ein Schacht führt nach oben." % ("leer, die Herzen sind frei" if frei else "zerschlagen"))

# ---------------------------------------------------------------- Schacht zurück ans Licht
static func schacht_oeffnen(gr: Gruft) -> void:
	var g: Node = gr.game
	var s: Dictionary = gr.schacht
	s.offen = true
	var n := Node3D.new()
	g.add_child(n)
	n.global_position = s.pos
	g.stimmung.append(Stimmung.lichtstrahl(n, Vector3.ZERO, 9.0, 1.7, Color(0.75, 0.85, 1.0), 0.45, 0.05))
	var seil := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.035
	cm.height = 9.0
	cm.radial_segments = 6
	seil.mesh = cm
	seil.material_override = Deko.mat("seil", Color(0.55, 0.45, 0.3))
	seil.position = Vector3(0.3, 4.5, 0)
	n.add_child(seil)
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.8, 1.0)
	l.light_energy = 1.8
	l.omni_range = 6.0
	l.position = Vector3(0, 3.0, 0)
	n.add_child(l)
	g.lichter.append(l)
	var lab := _label(n, "Schacht nach oben", 3.6, Color(0.75, 0.85, 1.0))
	lab.visible = true
	s["n"] = n
	Zierwelt.bodenzeichen(n, Vector3.ZERO, 1.3, "sonne", Color(0.75, 0.85, 1.0), 0.5, 0.02)

# ---------------------------------------------------------------- Takt
static func takt(gr: Gruft, _delta: float) -> void:
	var g: Node = gr.game
	var h: Hero = g.hero
	var hp := h.global_position
	var frei: bool = g.hud.overlay == null and not h.dead
	for d in gr.tueren:
		if d.offen:
			continue
		var dist: float = _flach(hp, d.pos)
		d.label.visible = dist < 9.0
		match d.art:
			"holz":
				if dist < 3.4:
					tuer_oeffnen(g, d)
			"hueter":
				if dist < 4.2:
					tuer_oeffnen(g, d)
					var kh: Foe = gr.kleinhueter
					if kh and kh.state == Foe.St.SLEEP:
						g.get_tree().create_timer(1.2).timeout.connect(func():
							if is_instance_valid(kh) and kh.state == Foe.St.SLEEP:
								kh.wake())
					g.hud.banner(Gruft.KLEINHUETER.get(kh.typ if kh else "", {"satz": ""}).satz, (kh.disp_name if kh else "").to_upper(), 4.0)
			"siegel":
				if dist < 3.6 and not d.gesagt:
					d.gesagt = true
					g.hud.toast("Versiegelt. Irgendwo in der Nähe muss ein Hebel sein.", 3.0)
				elif dist > 7.0:
					d.gesagt = false
	for s in gr.saerge:
		if s.offen:
			continue
		var dist: float = _flach(hp, s.pos)
		s.label.visible = dist < 7.0
		if dist < 1.9 and frei:
			sarg_oeffnen(gr, s)
	for s in gr.schalen:
		if not s.an and _flach(hp, s.pos) < 2.4:
			schale_entzuenden(gr, s)
	if not gr.hebel.is_empty() and not gr.hebel.gezogen:
		var dist: float = _flach(hp, gr.hebel.pos)
		gr.hebel.label.visible = dist < 8.0
		if dist < 1.8 and frei:
			hebel_ziehen(gr)
	if not gr.schrein.is_empty() and not gr.schrein.done:
		var dist: float = _flach(hp, gr.schrein.pos)
		gr.schrein.label.visible = dist < 9.0
		if dist > 4.0:
			gr.schrein.gefragt = false
		if dist < 2.3 and frei and not gr.schrein.gefragt:
			gr.schrein.gefragt = true
			schrein_fragen(gr)
	if not gr.bruch.is_empty() and not gr.bruch.offen:
		var br: Dictionary = gr.bruch.br
		if not g.breakables.has(br):
			gr.bruch.offen = true
			g._chest(gr.bruch.versteck, 1)
			g.hud.toast("Hinter der Mauer: ein Versteck.", 2.6)
			g.sfx.play_at("ev_stein" if g.sfx._stream("ev_stein") else "hit1", gr.bruch.pos, 0.1)
		else:
			gr.bruch.label.visible = _flach(hp, gr.bruch.pos) < 6.0
	var k: Dictionary = gr.kruege
	if not k.is_empty():
		var dist: float = _flach(hp, k.pos)
		k.inschrift.visible = dist < 10.0
		if gr.fertig and not k.done:
			if dist > 5.0:
				k.gefragt = false
			if dist < 2.6 and frei and not k.gefragt:
				k.gefragt = true
				kruege_fragen(gr)

static func _flach(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

static func interagieren(gr: Gruft) -> bool:
	var g: Node = gr.game
	var hp: Vector3 = g.hero.global_position
	if not gr.kruege.is_empty() and gr.fertig and not gr.kruege.done and _flach(hp, gr.kruege.pos) < 3.5:
		kruege_fragen(gr)
		return true
	if not gr.schrein.is_empty() and not gr.schrein.done and _flach(hp, gr.schrein.pos) < 3.5:
		schrein_fragen(gr)
		return true
	return false
