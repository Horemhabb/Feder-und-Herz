class_name Welt extends RefCounted
# Baut aus einer generierten Karte (karte.gd) die 3D-Stunde: Böden je Stundenart, Mauern mit ihrer Höhe (niedrige Reste
# versperren nur den Weg, nicht Sicht und Geschosse), Türme, Hindernisse (Felsen, Glasnadeln, Einrichtung), Wandfackeln,
# Teppiche, Truhen, Fässer, Rudel und den Hüter. Mauern derselben Art werden je Abschnitt zu einem Körper zusammengefasst
# und mit dem Durchblick-Shader (mauer.gdshader) gezeichnet, damit die Figur hinter Mauern sichtbar bleibt.

const C := Karte.CELL
const LOW_LAYER := 32      # Ebene 6: versperrt nur den Weg (niedrige Mauerreste)
const FELD := 6            # Abschnitt in Zellen, zu dem Mauern und Böden zusammengefasst werden
const MAX_TORCHES := 14

# Oberflächen je Stundenart: Mauer, Raumboden, Gang, Gelände (Namen aus main.gd › SURF)
const LOOK := {
	"": {"wall": "sandstein", "room": "pflaster", "path": "sand", "ground": "sand_aussen"},
	"ruin": {"wall": "lehm", "room": "feld", "path": "sand", "ground": "sand_aussen"},
	"tomb": {"wall": "grab", "room": "gruft", "path": "pflaster", "ground": "sand_aussen"},
	"glass": {"wall": "glaswand", "room": "glas", "path": "sand", "ground": "sand_aussen"},
	"vault": {"wall": "hoehle", "room": "hoehlenboden", "path": "pflaster", "ground": "sand_aussen"},
}
# Einrichtung (DPROPS-Nummern der 2D-Fassung) als KayKit-Stücke
const DECO := {0: "barrel_large", 1: "crates_stacked", 2: "candle_triple", 3: "box_large", 6: "sword_shield_gold", 7: "coin_stack_large",
	8: "rubble_large", 10: "trunk_large_A", 11: "rubble_half", 12: "candle_triple", 14: "barrel_small_stack", 15: "coin_stack_large"}
const KRUG_HINDERNIS := [0, 1, 3, 14]   # Amphore, Kisten, Kiste, Krüge: zerbrechlich wie die Fässer (k.casks)

var g: Node
var k: Karte
var look: Dictionary
var merge := {}

func _init(game: Node, karte: Karte) -> void:
	g = game
	k = karte
	look = LOOK.get(k.kind if k.indoor else "", LOOK[""])

static func cell_pos(p: Vector2) -> Vector3:
	return Vector3(p.x * C, 0, p.y * C)

func bauen() -> void:
	g.astar.region = Rect2i(0, 0, Karte.GW, Karte.GH)
	g.astar.cell_size = Vector2(C, C)
	g.astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.astar.update()
	for y in Karte.GH:
		for x in Karte.GW:
			if k.wall(x, y):
				g.astar.set_point_solid(Vector2i(x, y), true)
	Aufbau.mark("plan:wegenetz")
	await Aufbau.atem(g)
	await _ground()
	Aufbau.mark("boden")
	await Aufbau.atem(g)
	_floors()
	Aufbau.mark("boden:flaechen")
	await Aufbau.atem(g)
	await _walls()
	Aufbau.mark("mauern")
	await Aufbau.atem(g)
	await _baukunst()
	Aufbau.mark("baukunst")
	await Aufbau.atem(g)
	_friese()
	await Aufbau.atem(g)
	_edges()
	await Aufbau.atem(g)
	_rugs()
	Aufbau.mark("dinge:raender")
	await Aufbau.atem(g)
	await _obstacles()
	Aufbau.mark("dinge:hindernisse")
	await Aufbau.atem(g)
	await _deko()
	_sconces()
	Aufbau.mark("dinge:deko")
	await Aufbau.atem(g)
	for c in k.chests:
		g._chest(cell_pos(c.p), c.tier)
	for p in k.casks:
		var pos := cell_pos(p)
		var n: Node3D = g._piece(["barrel_large", "barrel_small_stack", "crates_stacked", "box_large"].pick_random(), pos, randf() * TAU, Vector3.ONE * 0.7)
		var body: StaticBody3D = g._box(pos, Vector3(0.9, 1.2, 0.9))
		g.astar.set_point_solid(g._sub(pos), true)
		g.breakables.append({"n": n, "body": body, "sub": g._sub(pos), "pos": pos})
	g.start_pos = cell_pos(k.start)
	Aufbau.mark("dinge:truhen")
	await Aufbau.atem(g)
	_stimmung()
	for st in k.sites:
		g.add_site(st.kind, cell_pos(st.p), st.v)
		await Aufbau.atem(g)
	Aufbau.mark("dinge:orte")
	await Aufbau.atem(g)
	await _packs()
	Aufbau.mark("rudel")
	await Aufbau.atem(g)
	g.boss = g._spawn("boss", cell_pos(k.lair), 99, "", g.hdef)
	g.boss.home_face = atan2(k.start.x - k.lair.x, k.start.y - k.lair.y)
	# der Platz des Hüters: ein Bannkreis glüht auf dem Boden. Liegt das gemalte Zeichen seiner Geschichte vor
	# (zierwelt.gd › HUETER), dreht sich das langsam auf dem Boden und wird im Kampf mit jeder Phase heller (main.gd).
	var bc := Color(1.0, 0.92, 0.8).lerp(Color(str(g.hdef.boss.get("col", "#ffd890"))), 0.25)
	g.arena_zeichen = Zierwelt.bodenzeichen(g, cell_pos(k.lair), 5.2, Zierwelt.hueter_zeichen(Spiel.fall), bc, 0.45, 0.025, true)
	if g.arena_zeichen == null:
		g.stimmung.append(Stimmung.runenkreis(g, cell_pos(k.lair), 4.4, Color(1.0, 0.42, 0.2), 0.42))
	g.boss.face = g.boss.home_face
	if g.boss.model:
		g.boss.model.rotation.y = g.boss.face

# ---------------------------------------------------------------- Boden
func _ground() -> void:
	# Freiland (4.4): Dünen, Senken und Wälle aus gelaende.gd; Pflaster und Wege liegen dort im selben Netz
	# und gehen weich in den Sand über (boden.gdshader). Im Dungeon bleibt der Boden eben.
	if not k.indoor:
		# in vier Schritten (Raster, Abstand, Höhe, Netz), dazwischen darf ein Bild durch (aufbau.gd, 4.6.2)
		for i in Gelaende.SCHRITTE.size():
			await Gelaende.schritt(g, k, i)
			Aufbau.mark("boden:" + str(Gelaende.SCHRITTE[i]))
			await Aufbau.atem(g)
		return
	Gelaende.aus()
	# Gelände als Gitter mit Farbflecken (hellere Verwehungen, dunklere Senken): der Sand wirkt nicht wie eine Tapete.
	# Im Dungeon liegt es im Dunkeln: nur eine Ahnung von Sand zwischen den Mauern.
	# Boden-Shader (main.gd › boden_mat) mit Farbe aus den Ecken; die Tönung gilt für diese Stunde
	var gm: ShaderMaterial = g.boden_mat(look.ground, true)
	gm.set_shader_parameter("tint", Color(0.3, 0.27, 0.24) if k.indoor else Color(0.86, 0.74, 0.56))
	var per: float = g.surf(look.ground).get_meta("period")
	var noise := FastNoiseLite.new()
	noise.seed = randi()
	noise.frequency = 0.035
	var fine := FastNoiseLite.new()
	fine.seed = randi()
	fine.frequency = 0.16
	var pad := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := func(x: float, z: float) -> Color:
		var n: float = noise.get_noise_2d(x, z) * 0.75 + fine.get_noise_2d(x, z) * 0.25
		var v := clampf(0.82 + n * 0.55, 0.5, 1.25)
		return Color(v, v * (0.97 + n * 0.06), v * (0.92 - n * 0.1))
	for cy in range(-pad, Karte.GH + pad):
		for cx in range(-pad, Karte.GW + pad):
			var x0 := cx * C
			var z0 := cy * C
			var pts := [Vector3(x0, 0, z0 + C), Vector3(x0 + C, 0, z0 + C), Vector3(x0 + C, 0, z0), Vector3(x0, 0, z0)]
			for i in [0, 2, 1, 0, 3, 2]:
				var p: Vector3 = pts[i]
				st.set_normal(Vector3.UP)
				st.set_color(col.call(p.x, p.z))
				st.set_uv(Vector2(p.x, p.z) / per)
				st.add_vertex(p)
	st.set_material(gm)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	g.add_child(mi)
	mi.global_position = Vector3(0, -0.05, 0)

func _floors() -> void:
	if not k.indoor:
		return   # Freiland: Pflaster und Wege zeichnet das Gelände (gelaende.gd)
	var parts := {}
	# Türzellen (4.5): Dort liegt das Pflaster ganz, als Schwelle zum Vorplatz
	var tuer := {}
	for td in k.tueren:
		var q := Vector2i(int(td.p.x), int(td.p.y))
		tuer[q] = true
		tuer[q - (Vector2i(1, 0) if td.achse == 0 else Vector2i(0, 1))] = true
	for y in Karte.GH:
		for x in Karte.GW:
			var f := k.flr[Karte.gi(x, y)]
			var name: String
			if k.indoor:
				if k.wall(x, y):
					continue
				name = look.room if f == 0 else look.path
			elif f == 2:
				name = "pflaster"
			elif f == 3:
				name = "weg"
			else:
				continue   # Freiland: das Gelände trägt den Sand
			var key := "%s|%d|%d" % [name, x / FELD, y / FELD]
			if not parts.has(key):
				parts[key] = [name, []]
			# Freiland (4.5): Die Mauer steht in der Mitte ihrer Zelle; auf den Randzellen eines Hauses liegt der Boden
			# nur innen: ein Viertel der Zelle, dessen Mitte zwischen den Mauerlinien liegt.
			var b: Variant = null
			if not k.indoor and f == 2:
				b = _bau_bei(x, y)
			if b == null:
				if not k.wall(x, y):
					parts[key][1].append(Rect2(x, y, 1, 1))
				continue
			var rand: bool = x == b.x or y == b.y or x == b.x + b.w - 1 or y == b.y + b.h - 1
			if tuer.has(Vector2i(x, y)) or not rand:
				parts[key][1].append(Rect2(x, y, 1, 1))   # Tür, Innenraum, Zwischenwand
				continue
			for qy in 2:
				for qx in 2:
					var mx := x + qx * 0.5 + 0.25
					var my := y + qy * 0.5 + 0.25
					if mx > b.x + 0.5 and mx < b.x + b.w - 0.5 and my > b.y + 0.5 and my < b.y + b.h - 0.5:
						parts[key][1].append(Rect2(x + qx * 0.5, y + qy * 0.5, 0.5, 0.5))
	for key in parts:
		if parts[key][1].is_empty():
			continue
		var name: String = parts[key][0]
		var mat: ShaderMaterial = g.boden_mat(name)
		var per: float = mat.get_meta("period")
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for c in parts[key][1]:
			var x0: float = c.position.x * C
			var z0: float = c.position.y * C
			var x1: float = x0 + c.size.x * C
			var z1: float = z0 + c.size.y * C
			g._quad(st, Vector3(x0, 0.02, z1), Vector3(x1, 0.02, z1), Vector3(x1, 0.02, z0), Vector3(x0, 0.02, z0), Vector3.UP,
				Vector2(x0, z1) / per, Vector2(x1, z1) / per, Vector2(x1, z0) / per, Vector2(x0, z0) / per)
		st.set_material(mat)
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		g.add_child(mi)

func _bau_bei(x: int, y: int) -> Variant:
	for b in k.bauten:
		if x >= b.x and y >= b.y and x < b.x + b.w and y < b.y + b.h:
			return b
	return null

# ---------------------------------------------------------------- Mauern
static func wall_m(h: int) -> float:
	# Mauerhöhe der 2D-Fassung (96 = volle Mauer) in Metern; Türme ragen hoch auf
	return clampf(h / 96.0 * 3.6, 0.5, 9.6)

func _visible_wall(x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if not k.wall(x + dx, y + dy):
				return true
	return false

func _walls() -> void:
	if not k.indoor:
		await _walls_freiland()
		return
	var name: String = look.wall
	var per: float = g.surf(name).get_meta("period")
	for y in Karte.GH:
		await Aufbau.atem(g)   # Zeile für Zeile (aufbau.gd)
		for x in Karte.GW:
			if not k.wall(x, y) or not _visible_wall(x, y):
				continue
			var hpx := k.height(x, y)
			var h := wall_m(hpx)
			var pos := Vector3((x + 0.5) * C, 0, (y + 0.5) * C)
			# 4.5: ein Pfeiler allein im Raum (Hallen) ist eine Papyrussäule statt eines Steinwürfels
			if _einzeln(x, y):
				Baukunst.saeule(g, pos, name, maxf(1.0, h / 3.6) * 1.15)
				var sb: StaticBody3D = g._box(pos, Vector3(1.3, maxf(h, 1.0), 1.3))
				sb.collision_layer = 1
				continue
			var surf_name := name if hpx != Karte.TOWER else "sandstein"
			var mat: StandardMaterial3D = g.surf(surf_name)
			var uoff: float = [0.0, 0.5, 0.25, 0.75][(x * 3 + y * 5) % 4]
			_add_merge(surf_name, g._block_mesh(Vector3(C, h, C), mat, uoff), Transform3D(Basis(), pos), x, y)
			var body: StaticBody3D = g._box(pos, Vector3(C, maxf(h, 1.0), C))
			body.collision_layer = 1 if hpx >= 50 else LOW_LAYER
			if h >= 3.5 and hpx != Karte.TOWER:
				_glieder(x, y, per)
	for key in merge:
		await Aufbau.atem(g)
		var mi := MeshInstance3D.new()
		mi.mesh = merge[key][0].commit()
		mi.material_override = g.cut_mat(merge[key][1])
		g.add_child(mi)
	merge.clear()

func _einzeln(x: int, y: int) -> bool:
	return not (k.wall(x + 1, y) or k.wall(x - 1, y) or k.wall(x, y + 1) or k.wall(x, y - 1))

# Sockel, Rundstab und Hohlkehle an jeder Fläche einer massiven Mauer, die zu einem Raum zeigt (baukunst.gd).
# Die Profile kommen in denselben Abschnitt wie die Mauer: kein Zeichenaufruf mehr.
func _glieder(x: int, y: int, per: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := x * C
	var z0 := y * C
	var any := false
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
		if k.wall(x + d.x, y + d.y):
			continue
		any = true
		# Kante der Fläche (gegen den Uhrzeigersinn um die Zelle) und die Nachbarn an ihren Enden
		var n := Vector2(d)
		var ent := Vector2(-d.y, d.x)
		var mitte := Vector2(x0 + C / 2, z0 + C / 2) + n * (C / 2)
		var a := mitte - ent * (C / 2)
		var b := mitte + ent * (C / 2)
		var e := []
		for sg in [-1, 1]:
			var nb := Vector2i(x + int(ent.x) * sg, y + int(ent.y) * sg)
			# läuft die Mauer weiter (Nachbar Mauer, davor frei): bündig; knickt sie nach außen weg (Nachbar frei): Überstand
			e.append(0.36 if not k.wall(nb.x, nb.y) else 0.0)
		Baukunst.gliederung(st, a, b, n, e[0], e[1], per)
		if e[1] > 0.0:
			Baukunst.eckstab(st, b, per)
	if not any:
		return
	st.generate_tangents()
	_add_merge(look.wall, st.commit(), Transform3D.IDENTITY, x, y)

# Freiland (4.5): dünne Mauern durch die Mitte der Zellen (Häuser, Höfe, Wehrmauer, Kapelle) und gegliederte Türme
func _walls_freiland() -> void:
	var teile := {}
	var holen := func(surf_name: String, x: int, y: int) -> SurfaceTool:
		var key := "%s|%d|%d" % [surf_name, x / FELD, y / FELD]
		if not teile.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			teile[key] = [st, surf_name]
		return teile[key][0]
	for y in Karte.GH:
		await Aufbau.atem(g)   # Zeile für Zeile (aufbau.gd)
		for x in Karte.GW:
			if not k.wall(x, y):
				continue
			var hpx := k.height(x, y)
			if hpx == Karte.TOWER:
				var pos := Vector3((x + 0.5) * C, 0, (y + 0.5) * C)
				var tb: StaticBody3D = g._box(pos, Vector3(C, wall_m(hpx), C))
				tb.collision_layer = 1
				continue
			var surf_name := Baukunst.oberflaeche(k.stil_von(x, y))
			for kb in Baukunst.zelle(k, x, y, holen.call(surf_name, x, y), Baukunst.periode(g, surf_name)):
				var body: StaticBody3D = g._box(kb[0], kb[1])
				body.collision_layer = kb[2]
	for t in k.towers:
		Baukunst.turm(holen.call("sandstein", t.x + 2, t.y + 2), t.x * C, t.y * C, g.surf("sandstein").get_meta("period"))
	for key in teile:
		await Aufbau.atem(g)
		var st: SurfaceTool = teile[key][0]
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = Baukunst.schnitt(g, teile[key][1])
		g.add_child(mi)

# Türen, Hausrat und Mattendächer der Häuser (karte.gd › _haus)
func _baukunst() -> void:
	if not k.tueren.is_empty():
		var stein := SurfaceTool.new()
		stein.begin(Mesh.PRIMITIVE_TRIANGLES)
		var wand := SurfaceTool.new()
		wand.begin(Mesh.PRIMITIVE_TRIANGLES)
		var holz := SurfaceTool.new()
		holz.begin(Mesh.PRIMITIVE_TRIANGLES)
		for td in k.tueren:
			Baukunst.tuer(k, td, stein, wand, holz)
		for z in [[stein, g.cut_mat("sandstein_sims")], [wand, Baukunst.schnitt(g, "lehm")], [holz, Baukunst.holz()]]:
			var st: SurfaceTool = z[0]
			var arr := st.commit_to_arrays()
			if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null or (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
				continue
			var mi := MeshInstance3D.new()
			st.generate_tangents()
			mi.mesh = st.commit()
			mi.material_override = z[1]
			g.add_child(mi)
	for h in k.hausrat:
		Baukunst.hausrat(g, h)
		await Aufbau.atem(g)
	for v in k.vordaecher:
		Baukunst.vordach(g, v)
		await Aufbau.atem(g)

# Friese (4.3): bemalte Bänder aus ComfyUI (textures/fries/) an Mauern, die zu einem Raum zeigen und lang genug
# sind, dass man das Band liest. Nur Flächen, die der Kamera zugewandt sind (sie schaut immer von +X/+Z herab), nur
# volle Mauern, nur Läufe ab drei Zellen, und nicht jeder: So wirkt es wie Wandmalerei, nicht wie Tapete.
# Das Band auf halber Höhe liegt unter den Wandfackeln (2,2 m), das obere dicht unter der Mauerkrone (Mauer 3,6 m).
const FRIES_MITTE := [0.95, 1.8]
const FRIES_OBEN := [2.78, 3.52]
const FRIES_MIN := 3

func _friese() -> void:
	if not k.indoor:
		return
	var wahl: Array = Zierwelt.fries_der_stunde(Spiel.fall)
	var mats := []
	for i in 2:
		var m: ShaderMaterial = Zierwelt.fries_mat(wahl[i], g.MAUER_SHADER, g.low_gfx)
		mats.append(m)
	if mats[0] == null and mats[1] == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = Spiel.fall * 131 + 7
	var teile := {}
	# +Z: Mauerzelle mit Raum südlich davon, Lauf entlang x; +X: Raum östlich, Lauf entlang z
	for achse in 2:
		for a in (Karte.GH if achse == 0 else Karte.GW):
			var lauf := []
			for b in range((Karte.GW if achse == 0 else Karte.GH) + 1):
				var x := b if achse == 0 else a
				var y := a if achse == 0 else b
				if b < (Karte.GW if achse == 0 else Karte.GH) and _fries_zelle(x, y, achse):
					lauf.append(Vector2i(x, y))
					continue
				if lauf.size() >= FRIES_MIN and rng.randf() < 0.75:
					for i in 2:
						if mats[i] != null:
							_fries_lauf(teile, lauf, achse, wahl[i], FRIES_OBEN if i == 1 else FRIES_MITTE)
				lauf = []
	for key in teile:
		var mi := MeshInstance3D.new()
		teile[key][0].generate_tangents()
		mi.mesh = teile[key][0].commit()
		mi.material_override = Zierwelt.fries_mat(teile[key][1], g.MAUER_SHADER, g.low_gfx)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)

func _fries_zelle(x: int, y: int, achse: int) -> bool:
	var nx := x if achse == 0 else x + 1
	var ny := y + 1 if achse == 0 else y
	if not k.in_grid(nx, ny) or not k.wall(x, y) or k.wall(nx, ny):
		return false
	var hpx := k.height(x, y)
	return hpx != Karte.TOWER and wall_m(hpx) >= 3.5 and k.flr[Karte.gi(nx, ny)] == 0

func _fries_lauf(teile: Dictionary, lauf: Array, achse: int, id: String, hoehe: Array) -> void:
	var v: Array = Zierwelt.FRIES_V.get(id, [0.0, 1.0])
	var tex: Texture2D = load(Zierwelt.FRIES % id)
	var band: float = hoehe[1] - hoehe[0]
	var periode: float = band * float(tex.get_width()) / (float(tex.get_height()) * (v[1] - v[0]))
	var y0: float = hoehe[0]
	var y1: float = hoehe[1]
	for c in lauf:
		# doppelt so große Abschnitte wie bei den Mauern: wenige Bänder, wenige Zeichenaufrufe
		var key := "%s|%d|%d" % [id, c.x / (FELD * 2), c.y / (FELD * 2)]
		if not teile.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			teile[key] = [st, id]
		var st: SurfaceTool = teile[key][0]
		if achse == 0:
			# Fläche nach +Z, eine Handbreit vor der Mauer; u läuft mit x weiter, so stößt das Band nahtlos an
			var z: float = (c.y + 1) * C + 0.02
			var x0: float = c.x * C
			var x1: float = x0 + C
			g._quad(st, Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3(0, 0, 1),
				Vector2(x0 / periode, v[1]), Vector2(x1 / periode, v[1]), Vector2(x1 / periode, v[0]), Vector2(x0 / periode, v[0]))
		else:
			# Fläche nach +X; von dort gesehen liegt rechts −Z
			var x: float = (c.x + 1) * C + 0.02
			var z0: float = c.y * C
			var z1: float = z0 + C
			g._quad(st, Vector3(x, y0, z1), Vector3(x, y0, z0), Vector3(x, y1, z0), Vector3(x, y1, z1), Vector3(1, 0, 0),
				Vector2(-z1 / periode, v[1]), Vector2(-z0 / periode, v[1]), Vector2(-z0 / periode, v[0]), Vector2(-z1 / periode, v[0]))

func _add_merge(surf_name: String, mesh: ArrayMesh, xf: Transform3D, x: int, y: int) -> void:
	var key := "%s|%d|%d" % [surf_name, x / FELD, y / FELD]
	if not merge.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		merge[key] = [st, surf_name]
	merge[key][0].append_from(mesh, 0, xf)

func _edges() -> void:
	# unsichtbare Grenze ringsum: im Freiland steht sonst nichts am Rand
	var w := Karte.GW * C
	var h := Karte.GH * C
	for b in [[Vector3(w / 2.0, 0, -1.0), Vector3(w + 4, 3, 2)], [Vector3(w / 2.0, 0, h + 1.0), Vector3(w + 4, 3, 2)],
			[Vector3(-1.0, 0, h / 2.0), Vector3(2, 3, h + 4)], [Vector3(w + 1.0, 0, h / 2.0), Vector3(2, 3, h + 4)]]:
		var body: StaticBody3D = g._box(b[0], b[1])
		body.collision_layer = LOW_LAYER

# Teppiche (3.0): gewebt statt einfarbig. Das Muster wird einmal je Farbe und Format gerechnet: goldene Borte,
# dunkle Zierlinie, ein Feld mit Webstruktur und Rauten, an den Schmalseiten Fransen.
static var rug_tex := {}

static func _rug_bild(col: Color, quer: float) -> ImageTexture:
	var key := "%s_%d" % [col.to_html(false), int(round(quer * 2.0))]
	if rug_tex.has(key):
		return rug_tex[key]
	var w := int(clampf(64.0 * quer, 64.0, 256.0))
	var h := 64
	var img := Image.create(w, h, true, Image.FORMAT_RGB8)
	var feld := Color(col.r * 0.72, col.g * 0.72, col.b * 0.72)
	var borte := Color(0.5, 0.38, 0.17)
	var hell := feld.lightened(0.22)
	var dunkel := feld.darkened(0.45)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for y in h:
		for x in w:
			var rx: int = mini(x, w - 1 - x)        # Abstand zum Rand
			var ry: int = mini(y, h - 1 - y)
			var r: int = mini(rx, ry)
			var c := feld
			if rx < 3:
				c = borte if (y / 2) % 2 == 0 else dunkel     # Fransen an den Schmalseiten
			elif r < 7:
				c = borte
			elif r < 9:
				c = dunkel
			elif r < 11:
				c = hell
			else:
				# Rauten entlang der Mitte, dazwischen feine Querstreifen
				var u := float((x - 11) % 22) / 22.0 - 0.5
				var v := float(y) / float(h) - 0.5
				var raute := absf(u) * 2.0 + absf(v) * 3.2
				if raute < 0.5:
					c = borte if raute > 0.32 else hell
				elif (x + y) % 9 == 0:
					c = dunkel.lerp(feld, 0.5)
			var web := 0.92 + 0.08 * float((x + y * 3) % 2) + rng.randf_range(-0.035, 0.035)   # Webstruktur
			img.set_pixel(x, y, Color(c.r * web, c.g * web, c.b * web))
	img.generate_mipmaps()
	rug_tex[key] = ImageTexture.create_from_image(img)
	return rug_tex[key]

func _rugs() -> void:
	for r in k.rugs:
		var m := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		var lang: float = maxf(r.w, r.h) * C
		var kurz: float = minf(r.w, r.h) * C
		pm.size = Vector2(lang, kurz)
		m.mesh = pm
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _rug_bild(r.col, lang / kurz)
		mat.roughness = 1.0
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.material_override = mat
		g.add_child(m)
		m.global_position = Vector3((r.x + r.w / 2.0) * C, 0.045, (r.y + r.h / 2.0) * C)
		if r.h > r.w:
			m.rotation.y = PI / 2

# ---------------------------------------------------------------- Hindernisse
func _obstacles() -> void:
	for o in k.obst:
		await Aufbau.atem(g)   # ein Hindernis nach dem anderen (aufbau.gd)
		var pos := cell_pos(o.p)
		var r: float = o.r * C
		match o.kind:
			"rock":
				Deko.fels(g, pos, clampf(r * 1.05, 0.6, 1.7), _rock_tint())
			"ruin":
				var lying := randf() < 0.4
				Deko.stumpf(g, pos, randf_range(0.9, 2.6) if not lying else randf_range(1.2, 1.8), lying)
			"needle", "star":
				# im Freiland und auf den Feldern wachsen hier Bäume und Sträucher (4.4); Glas nur in den Glasstunden
				if o.kind == "needle" and not k.kind in ["glass", "vault"]:
					Pflanzen.gehoelz(g, pos, r)
					var stamm: StaticBody3D = g._box(pos, Vector3(0.6, 1.6, 0.6) if r > 0.85 else Vector3(r, 1.0, r))
					stamm.collision_layer = LOW_LAYER
					g.mark_solid(pos, Vector3(r * 1.2, 1.6, r * 1.2))
					continue
				_needle(pos, r, Color(0.56, 0.89, 0.88) if o.kind == "needle" else Color(0.75, 0.6, 1.0))
			"tomb":
				Deko.sarkophag(g, pos, randf() * TAU)
			"d":
				if o.v == 9:
					_column(pos, r)
				elif o.v in KRUG_HINDERNIS:
					# Krüge und Kisten im Weg (Feinschliff 4.5): sehen aus wie die zerbrechlichen, also zerbrechen sie auch,
					# geben aber fast nichts her (main.gd › smash_around, „karg“)
					var n: Node3D = g._piece(DECO.get(o.v, "box_large"), pos, randf() * TAU, Vector3.ONE * clampf(r * 1.6, 0.6, 1.4))
					var kb: StaticBody3D = g._box(pos, Vector3(r * 1.5, 1.6, r * 1.5))
					kb.collision_layer = LOW_LAYER if r < 0.6 else 1
					g.astar.set_point_solid(g._sub(pos), true)
					g.breakables.append({"n": n, "body": kb, "sub": g._sub(pos), "pos": pos, "karg": true})
					continue
				else:
					g._piece(DECO.get(o.v, "box_large"), pos, randf() * TAU, Vector3.ONE * clampf(r * 1.6, 0.6, 1.4))
		var body: StaticBody3D = g._box(pos, Vector3(r * 1.5, 1.6, r * 1.5))
		body.collision_layer = LOW_LAYER if o.kind != "needle" and o.kind != "star" and r < 0.6 else 1
		g.mark_solid(pos, Vector3(r * 1.5, 1.6, r * 1.5))

func _rock_tint() -> Color:
	var c := Color(g.hdef.pal.rockL)
	return Color(c.r * 1.9, c.g * 1.8, c.b * 1.6)

# Kulisse mit Körper (Obelisken, Wächter, Palmen) und die Becken der Oase
func _deko() -> void:
	for d in k.deko:
		await Aufbau.atem(g)
		var pos := cell_pos(d.p)
		var size := Vector3(1.2, 3.0, 1.2)
		match d.kind:
			"obelisk":
				Deko.obelisk(g, pos)
			"anubis":
				Deko.anubis(g, pos, d.face)
				size = Vector3(1.8, 2.0, 1.8)
			"koloss":
				Deko.koloss(g, pos, d.face)
				size = Vector3(2.0, 3.0, 2.2)
			"palme":
				Deko.palme(g, pos, d.face)
				size = Vector3(0.5, 3.0, 0.5)
		var body: StaticBody3D = g._box(pos, size)
		body.collision_layer = LOW_LAYER if d.kind == "palme" else 1
		g.mark_solid(pos, size)
	for p in k.pools:
		await Aufbau.atem(g)
		var pos := cell_pos(p.p)
		var r: float = p.r * C
		Deko.becken(g, pos, r)
		var body: StaticBody3D = g._box(pos, Vector3(r * 1.5, 1.0, r * 1.5))
		body.collision_layer = LOW_LAYER
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if Vector2(dx, dy).length() <= p.r + 0.3:
					g.astar.set_point_solid(g._sub(pos + Vector3(dx * C, 0, dy * C)), true)

func _needle(pos: Vector3, r: float, col: Color) -> void:
	# Glasdruse aus dem Sand (4.4): mehrere sechskantige Nadeln aus einem Fuß, schräg und verschieden lang, statt eines
	# einzelnen Kegels. Dunkles Wüstenglas, das nur an den Kanten schimmert, ohne eigenes Licht.
	var v := randi() % 4
	var key := "druse_%d_%s" % [v, col.to_html()]
	if not Deko.cache.has(key):
		var rs := RandomNumberGenerator.new()
		rs.seed = 300 + v
		var gs := Gestalt.new()
		for i in rs.randi_range(4, 7):
			var w := rs.randf() * TAU
			var kipp := rs.randf_range(0.05, 0.6) if i > 0 else rs.randf_range(0.0, 0.15)
			var dir := (Vector3(cos(w) * sin(kipp), cos(kipp), sin(w) * sin(kipp))).normalized()
			var l := rs.randf_range(1.0, 2.0) if i > 0 else rs.randf_range(2.2, 3.0)
			var dicke := rs.randf_range(0.1, 0.17) * (1.4 if i == 0 else 1.0)
			var fuss := Vector3(cos(w), 0, sin(w)) * rs.randf_range(0.0, 0.25) - Vector3(0, 0.15, 0)
			gs.ringe([fuss, fuss + dir * l * 0.82, fuss + dir * l], [Vector2(dicke, dicke), Vector2(dicke * 0.92, dicke * 0.92), Vector2(0.004, 0.004)], 6, true)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(col.r * 0.2, col.g * 0.24, col.b * 0.26)
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.16
		mat.metallic = 0.35
		mat.roughness = 0.12
		mat.rim_enabled = true
		mat.rim = 0.6
		mat.rim_tint = 0.4
		Deko.cache[key] = gs.fertig(mat)
	var m := MeshInstance3D.new()
	m.mesh = Deko.cache[key]
	g.add_child(m)
	m.global_position = pos
	m.rotation.y = randf() * TAU
	m.scale = Vector3.ONE * clampf(r * 1.2, 0.8, 1.5)

# Säule (4.5): Papyrusbündel mit Fuß, Binden, offenem Kapitell und Deckplatte, im Stein der Stunde
func _column(pos: Vector3, r: float) -> void:
	Baukunst.saeule(g, pos, "sandstein" if not k.indoor else look.wall, 1.0)

func _sconces() -> void:
	var list: Array = k.sconces.duplicate()
	list.shuffle()
	for s in list.slice(0, MAX_TORCHES):
		var p := cell_pos(s.p)
		if not k.indoor:
			# dünne Mauer (4.5): die Lampe rückt an die Fläche der Mauer in der Mitte der Nachbarzelle
			var wc := Vector2i(int(s.p.x), int(s.p.y)) + (Vector2i(0, -1) if s.dir == 0 else Vector2i(-1, 0))
			var t := Baukunst.dicke(k.stil_von(wc.x, wc.y), k.height(wc.x, wc.y))
			var flaeche := (wc.y + 0.5) * C + t / 2.0 if s.dir == 0 else (wc.x + 0.5) * C + t / 2.0
			if s.dir == 0:
				p.z = flaeche + 0.03
			else:
				p.x = flaeche + 0.03
		if s.dir == 0:
			g._torch(p + Vector3(0, 2.2, 0.25), 0.0)
		else:
			g._torch(p + Vector3(0.25, 2.2, 0), PI / 2)

# ---------------------------------------------------------------- Rudel (03-world.js › newFall)
func _packs() -> void:
	var D := Spiel.D()
	var pid := 0
	for sp in k.spots:
		await Aufbau.atem(g)   # ein Rudel nach dem anderen (aufbau.gd)
		if sp.get("extra", false) and float(D.pack) < 0.8:
			continue
		var c := cell_pos(sp.p)
		if g.astar.is_point_solid(g._sub(c)):
			continue
		pid += 1
		var comp := Stunden.expand(g.hdef.packs.pick_random())
		comp = comp.slice(0, maxi(2, int(round(comp.size() * float(D.pack)))))
		var style: String = sp.style
		var way := []
		for wp in sp.get("way", []):
			way.append(cell_pos(wp))
		if way.is_empty():
			way = [c, c + Vector3(6, 0, 0)]
		var face := randf() * TAU
		if way.size() > 1:
			face = atan2(way[1].x - way[0].x, way[1].z - way[0].z)
		if style == "lager":
			g._campfire(c)
		var lead: Foe = null
		# Reigen (2.9): Ein reiner Schwarm aus Irrlichtern tanzt um eine leere Mitte. Um den ersten Reigen
		# der Stunde schwebt manchmal ein Ba, dem sein Name fehlt.
		var reigen: bool = comp.size() >= 5 and comp.all(func(x): return x == "wisp") and style != "hinterhalt"
		if reigen:
			style = "reigen"
			if not g.orte.hat_namenlos() and _namenlos_wuerfel():
				g.orte.namenlos(c, _fern_von(c), pid)
		for i in comp.size():
			var pos: Vector3 = g._pack_pos(style, c, face, i, comp.size())
			if not g.walkable(c, pos) or g.astar.is_point_solid(g._sub(pos)):
				pos = c + Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0))
			var el: String = ""
			if i == 0 and (sp.get("elite", false) or randf() < 0.2):
				el = Daten.ELITE.pick_random().id
			var f: Foe = g._spawn(comp[i], pos, pid, el, g.hdef)
			f.home_face = atan2(c.x - pos.x, c.z - pos.z) if style == "lager" else face
			f.face = f.home_face
			if f.model:
				f.model.rotation.y = f.face
			f.set_style(style, way)
			if reigen:
				f.reigen_c = c
				f.reigen_i = i
				f.reigen_n = comp.size()
			if style == "streife":
				f.lead = lead
				if lead == null:
					lead = f

# Der Ba ohne Namen erscheint nicht in jeder Stunde: Das Geheimnis soll sich nicht aufdrängen.
func _namenlos_wuerfel() -> bool:
	if "--namenlos" in OS.get_cmdline_user_args():
		return true
	var rng := RandomNumberGenerator.new()
	rng.seed = Spiel.fall * 7919 + Spiel.ba_heim * 31 + 3
	return rng.randf() < 0.7

# Das fehlende Stück liegt weit weg vom Reigen, an einer Stelle, wo sonst andere wachen
func _fern_von(c: Vector3) -> Vector3:
	var kand := []
	for sp in k.spots:
		var p := cell_pos(sp.p)
		if not g.astar.is_point_solid(g._sub(p)) and p.distance_to(c) > 14.0:
			kand.append(p)
	if kand.is_empty():
		return cell_pos(k.start) + Vector3(2.5, 0, 2.5)
	kand.sort_custom(func(a, b): return a.distance_to(c) > b.distance_to(c))
	var p: Vector3 = kand[randi() % maxi(1, kand.size() / 3)]
	return p + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))

# Atmosphäre je Stunde (2.6): Jede Art von Ort bekommt ihre eigene Luft. Alles Illusion aus Stimmung, bei „Grafik niedrig“ aus.
func _stimmung() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Spiel.fall * 977 + 5
	if not k.indoor:
		# Freiland: Dunst über dem Wasser, Mondlicht auf den Obelisken
		for p in k.pools:
			g.stimmung.append(Stimmung.nebel(g, cell_pos(p.p), (p.r + 2.5) * C * 2.0, Color(0.6, 0.72, 0.9), 0.3, 0.3))
		for d in k.deko:
			if d.kind == "obelisk":
				g.stimmung.append(Stimmung.lichtstrahl(g, cell_pos(d.p), 9.0, 2.2, Color(0.7, 0.8, 1.0), 0.22, 0.2, 0.5))
		return
	for r in k.rooms:
		if rng.randf() > 0.5:
			continue
		var p := cell_pos(Vector2(r.cx, r.cy))
		var gr := minf(float(r.w), float(r.h)) * C
		match k.kind:
			"ruin":      # Felder von Wernes: warmer Dunst über dem Feld, Spreu im Licht
				g.stimmung.append(Stimmung.nebel(g, p, gr * 1.1, Color(0.8, 0.7, 0.45), 0.26, 0.3))
				g.stimmung.append(Stimmung.staub(g, p + Vector3(0, 1.6, 0), Vector3(gr * 0.7, 3.0, gr * 0.7), Color(1.0, 0.85, 0.5), 28))
			"tomb":      # Grab des Königs: Licht fällt durch einen Schacht, Staub steht darin
				g.stimmung.append(Stimmung.lichtstrahl(g, p, 8.0, 2.4, Color(1.0, 0.82, 0.5), 0.36, 0.2, rng.randf() * TAU))
				g.stimmung.append(Stimmung.staub(g, p + Vector3(0, 2.5, 0), Vector3(2.4, 5.0, 2.4)))
			"glass":     # Rosetau: kalter Dunst über dem Glas, erloschene Sternzeichen im Boden
				g.stimmung.append(Stimmung.nebel(g, p, gr * 1.1, Color(0.5, 0.75, 0.9), 0.28, 0.25))
				var sz := Zierwelt.bodenzeichen(g, p, minf(3.0, gr * 0.34), "sterne", Color(0.55, 0.8, 1.0), 0.32, 0.015)
				if sz:
					g.stimmung.append(sz)
				else:
					g.stimmung.append(Stimmung.runenkreis(g, p, minf(2.6, gr * 0.3), Color(0.45, 0.8, 1.0), 0.32, ["nova", "meteor", "glass", "blink", "chain", "nova", "meteor", "glass"]))
			"vault":     # Höhle des Sokar: violetter Dunst, fahle Strahlen von den Krügen
				g.stimmung.append(Stimmung.nebel(g, p, gr * 1.1, Color(0.62, 0.45, 0.85), 0.3, 0.3))
				g.stimmung.append(Stimmung.lichtstrahl(g, p, 7.0, 1.6, Color(0.75, 0.6, 1.0), 0.26, 0.15, rng.randf() * TAU))
