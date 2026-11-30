class_name Beute extends Node3D
# Etwas, das am Boden liegt (05-update.js › Loot): ein Gegenstand, Scherben, Material, Isisblut oder eine Seite aus dem
# Buch des Thot. Gezeigt wird das Symbol aus dem Bildbogen der 2D-Fassung.
# 4.4 (Befunde C5, C6), nach dem Vorbild Diablo: Beute springt in einem kleinen Bogen heraus, ist einen Moment groß und
# deutlich, landet mit einem Klang und liegt dann klein und ordentlich am Boden, leicht zur Kamera geneigt. Die
# Seltenheit zeigt sich an Farbe, einem Schimmer am Boden, einem feinen Lichtstrahl und dem Schild, nicht an der Größe.
# Die Schilder rücken auseinander, wenn mehrere Teile beieinanderliegen (schilder_ordnen). Isisblut ist eine kleine
# Phiole mit rotem Trank, die sanft glimmt, schwebt und sich dreht.

var kind := ""     # "item", "shard", "mat", "blood", "page"
var item := {}
var mat := ""
var amount := 1
var page := -1
var age := 0.0
var von := Vector3.INF   # wo die Beute herausspringt (main.gd › drop); ohne: sie erscheint an Ort und Stelle
var spr: Node3D          # was man sieht (Bild oder Phiole)
var traeger: Node3D      # trägt Bild, Schatten und Schimmer; fliegt im Bogen, der Knoten selbst steht schon am Ziel
var schatten: MeshInstance3D
var schimmer: MeshInstance3D
var schild: Label3D
var schild_ziel := 0.0   # Versatz des Schildes in Schildpixeln (schilder_ordnen)
var t0 := 0.0
var groesse := 0.5       # Größe am Boden
var flug := 0.0          # Dauer des Bogens (0: kein Bogen)
var flug_von := Vector3.ZERO
var gelandet := false
var col := Color.WHITE

const FLUG := 0.55
const GROSS := 1.75          # so viel größer ist sie im Flug
const NEIGUNG := 68.0        # liegt fast flach, um so viel Grad zur Kamera aufgerichtet

static var klang_zuletzt := 0
static var ordnung_zuletzt := 0

func _ready() -> void:
	t0 = randf() * TAU
	add_to_group("beute")
	var icon := -1
	var text := ""
	var licht := false
	var strahl := false
	match kind:
		"item":
			col = Daten.RAR[item.rar].col
			icon = Daten.icon_of(item)
			groesse = 0.62
			text = Daten.item_name(item)
			licht = item.rar >= 2
			strahl = item.rar >= 2
		"shard":
			col = Color(0.95, 0.85, 0.55)
			icon = Daten.ICON.shard
			groesse = 0.42
		"mat":
			col = Daten.MATS[mat].col
			icon = Daten.ICON[mat]
			groesse = 0.45
		"page":
			col = Color(0.98, 0.9, 0.62)
			icon = Daten.ICON.evid
			groesse = 0.58
			text = "Buchseite"
			licht = true
			strahl = true
		"blood":
			col = Color(0.9, 0.18, 0.15)
			licht = true
			groesse = 0.5
	traeger = Node3D.new()
	add_child(traeger)
	var low: bool = _low()
	# Schatten: ein weicher dunkler Fleck, der die Beute auf den Boden stellt (im Flug kleiner)
	schatten = Wirkung.bodenfleck(Color(0.0, 0.0, 0.0, 0.5), Vector2(groesse * 1.3, groesse * 1.3), false)
	schatten.position.y = 0.03
	add_child(schatten)
	# Schimmer in der Farbe der Seltenheit (graue Gegenstände und Scherben ohne)
	var rar: int = item.get("rar", 0) if kind == "item" else (2 if kind == "page" else 0)
	if rar >= 1 or kind == "blood" or kind == "page":
		schimmer = Wirkung.bodenfleck(Color(col, 0.55 if rar >= 2 else 0.35), Vector2(groesse * 2.2, groesse * 2.2))
		schimmer.position.y = 0.04
		add_child(schimmer)
	if icon >= 0:
		var s := Sprite3D.new()
		s.texture = Daten.icon(icon)
		s.pixel_size = groesse / s.texture.get_width()
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		s.shaded = false
		spr = s
	else:
		spr = phiole()
	traeger.add_child(spr)
	if text != "":
		var l := Label3D.new()
		l.text = text
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.font_size = 40
		l.outline_size = 10
		l.modulate = col
		l.pixel_size = 0.0055
		l.position.y = 0.62
		Zierwelt.vorn(l)
		add_child(l)
		schild = l
		schild.visible = false   # erst nach dem Landen
		add_to_group("beute_schild")
	if licht and not low:
		var o := OmniLight3D.new()
		o.light_color = col
		o.light_energy = 0.7 if kind == "blood" else 1.0
		o.omni_range = 2.2 if kind == "blood" else 3.0
		o.position.y = 0.6
		add_child(o)
	if strahl:
		add_child(lichtstrahl(col))

static func _low() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	return tree != null and tree.current_scene != null and tree.current_scene.get("low_gfx") == true

# Ein feiner, weicher Lichtstrahl, der aus seltener Beute aufsteigt und nach oben ausläuft (dreht sich zur Kamera)
static func lichtstrahl(farbe: Color) -> MeshInstance3D:
	var k := "beute_strahl_bild"
	if not Wirkung.cache.has(k):
		var img := Image.create(16, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			var v := 1.0 - y / 127.0            # oben 0, unten 1
			var hoch := pow(v, 1.6) * (1.0 - pow(1.0 - v, 12.0) * 0.6)
			for x in 16:
				var q := 1.0 - absf((x + 0.5) / 8.0 - 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, q * q * hoch))
		img.generate_mipmaps()
		Wirkung.cache[k] = ImageTexture.create_from_image(img)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.32, 4.6)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = Wirkung.cache[k]
	m.albedo_color = Color(farbe.lerp(Color.WHITE, 0.25), 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 2.3
	return mi

# Die Phiole mit Lebenstrank: bauchiges Glas, darin roter Trank, ein Hals mit Goldband und ein Korken
static func phiole() -> Node3D:
	var k := "phiole"
	if not Wirkung.cache.has(k):
		var am := ArrayMesh.new()
		var st := SurfaceTool.new()
		# Trank (zuerst, damit das Glas darüber liegt)
		var trank := StandardMaterial3D.new()
		trank.albedo_color = Color(0.5, 0.02, 0.04)
		trank.roughness = 0.25
		trank.emission_enabled = true
		trank.emission = Color(0.85, 0.07, 0.05)
		trank.emission_energy_multiplier = 0.9
		var kugel := SphereMesh.new()
		kugel.radius = 0.105
		kugel.height = 0.19
		kugel.radial_segments = 14
		kugel.rings = 7
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(kugel, 0, Transform3D(Basis(), Vector3(0, 0.115, 0)))
		st.set_material(trank)
		st.commit(am)
		# Korken und Goldband
		var kork := StandardMaterial3D.new()
		kork.albedo_color = Color(0.55, 0.37, 0.2)
		kork.roughness = 0.95
		var zyl := CylinderMesh.new()
		zyl.top_radius = 0.048
		zyl.bottom_radius = 0.04
		zyl.height = 0.065
		zyl.radial_segments = 10
		zyl.rings = 1
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(zyl, 0, Transform3D(Basis(), Vector3(0, 0.345, 0)))
		st.set_material(kork)
		st.commit(am)
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(0.9, 0.7, 0.3)
		gold.metallic = 0.85
		gold.roughness = 0.3
		gold.emission_enabled = true
		gold.emission = Color(0.5, 0.35, 0.1)
		gold.emission_energy_multiplier = 0.4
		var band := CylinderMesh.new()
		band.top_radius = 0.056
		band.bottom_radius = 0.056
		band.height = 0.022
		band.radial_segments = 12
		band.rings = 1
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(band, 0, Transform3D(Basis(), Vector3(0, 0.3, 0)))
		st.set_material(gold)
		st.commit(am)
		# Glas: Bauch, Hals und Lippe, fast durchsichtig, glänzend
		var glas := StandardMaterial3D.new()
		glas.albedo_color = Color(0.9, 0.85, 0.95, 0.22)
		glas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glas.roughness = 0.06
		glas.metallic_specular = 0.9
		glas.rim_enabled = true
		glas.rim = 0.7
		glas.rim_tint = 0.3
		var bauch := SphereMesh.new()
		bauch.radius = 0.13
		bauch.height = 0.25
		bauch.radial_segments = 16
		bauch.rings = 8
		var hals := CylinderMesh.new()
		hals.top_radius = 0.045
		hals.bottom_radius = 0.05
		hals.height = 0.1
		hals.radial_segments = 12
		hals.rings = 1
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(bauch, 0, Transform3D(Basis(), Vector3(0, 0.125, 0)))
		st.append_from(hals, 0, Transform3D(Basis(), Vector3(0, 0.27, 0)))
		st.set_material(glas)
		st.commit(am)
		Wirkung.cache[k] = am
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = Wirkung.cache[k]
	mi.scale = Vector3.ONE * 1.5
	mi.position.y = -0.27   # Mitte der Phiole im Ursprung, damit sie sich um sich selbst dreht
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	# sanftes Glimmen hinter dem Glas statt einer grellen Fläche
	var g := Wirkung.scheibe(Color(0.95, 0.2, 0.12, 0.32), 0.75)
	g.position.y = -0.05
	n.add_child(g)
	n.rotation.z = 0.12
	return n

func _process(delta: float) -> void:
	var _u := Time.get_ticks_usec()
	_process_innen(delta)
	Protokoll.zeit("beute", _u)

func _process_innen(delta: float) -> void:
	if age == 0.0:
		_start()
	age += delta
	# liegt auf dem Gelände (gelaende.gd); nur setzen, wenn es sich ändert: jedes Setzen rückt alle Teile darunter neu
	var hy := Gelaende.hoehe(position.x, position.z)
	if absf(position.y - hy) > 0.0005:
		position.y = hy
	var t := Time.get_ticks_msec() * 0.001
	if not gelandet:
		var k := clampf(age / maxf(flug, 0.001), 0.0, 1.0) if flug > 0.0 else 1.0
		# Bogen: waagrecht gleichmäßig, senkrecht eine Wurfparabel; dazu ein Dreh im Flug
		var weg := flug_von.lerp(Vector3.ZERO, k)
		weg.y = flug_von.y * (1.0 - k) + 1.5 * 4.0 * k * (1.0 - k) * minf(1.0, flug)
		traeger.position = weg
		spr.scale = Vector3.ONE * lerpf(GROSS * 0.7, GROSS, minf(1.0, k * 3.0))
		if kind == "blood":
			spr.rotation.y += delta * 9.0
		schatten.position = Vector3(weg.x, 0.03, weg.z)
		schatten.scale = Vector3.ONE * lerpf(0.5, 1.0, k)
		if k >= 1.0:
			_landen()
		return
	# nach dem Landen: aus groß wird klein (in 0,35 s), dann ruhig
	var nach := age - flug
	var s := lerpf(GROSS, 1.0, _sanft(clampf(nach / 0.35, 0.0, 1.0)))
	spr.scale = Vector3.ONE * s
	if kind == "blood":
		# die Phiole schwebt knapp über dem Boden und dreht sich langsam
		traeger.position = Vector3(0, 0.42 + sin(age * 2.2 + t0) * 0.06, 0)
		spr.rotation.y += delta * 1.3
	if schimmer:
		var m: StandardMaterial3D = schimmer.material_override
		m.albedo_color.a = (0.5 if kind == "item" and item.rar >= 2 else 0.32) * (0.8 + 0.2 * sin(t * 2.4 + t0))
	if schild and schild.offset.y != schild_ziel:
		# am Ziel einrasten: jede Verschiebung baut das Schild neu (4.6.2: vorher kroch es ewig in kleinsten Schritten)
		var oy := lerpf(schild.offset.y, schild_ziel, 1.0 - exp(-delta * 12.0))
		schild.offset.y = schild_ziel if absf(oy - schild_ziel) < 0.25 else oy
	# die Schilder rücken auseinander: einmal je 0,15 s für alle zusammen
	if Time.get_ticks_msec() - ordnung_zuletzt > 150:
		ordnung_zuletzt = Time.get_ticks_msec()
		schilder_ordnen(get_tree())

static func _sanft(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)

func _start() -> void:
	# Der Knoten steht schon am Ziel (main.gd setzt die Stelle nach add_child); der Träger beginnt am Ort des Falls
	if von == Vector3.INF or (von - global_position).length() > 12.0:
		flug = 0.12   # erscheint an Ort und Stelle: nur ein kurzes Aufploppen
		flug_von = Vector3(0, 0.5, 0)
	else:
		flug = FLUG * randf_range(0.9, 1.1)
		var rel := von - global_position
		flug_von = Vector3(rel.x, 0.9, rel.z)
	traeger.position = flug_von
	spr.scale = Vector3.ONE * GROSS * 0.7

func _landen() -> void:
	gelandet = true
	age = flug
	traeger.position = Vector3.ZERO
	schatten.position = Vector3(0, 0.03, 0)
	schatten.scale = Vector3.ONE
	if spr is Sprite3D:
		# hinlegen: fast flach, zur Kamera (die von +x +z schaut) leicht aufgerichtet, ein wenig gedreht
		var s: Sprite3D = spr
		s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		s.basis = Basis(Vector3.UP, PI / 4 + randf_range(-0.25, 0.25)) * Basis(Vector3.RIGHT, -deg_to_rad(NEIGUNG))
		s.position.y = groesse * 0.2
	if schild:
		schild.visible = true
	# Klang beim Aufsetzen: Glas für die Phiole, Gold für Seltenes, sonst ein leises Klacken (nicht zwanzigmal zugleich)
	if Time.get_ticks_msec() - klang_zuletzt > 60 and flug > 0.2:
		klang_zuletzt = Time.get_ticks_msec()
		var g = get_tree().current_scene
		if g != null and g.get("sfx") != null:
			var rar: int = item.get("rar", 0) if kind == "item" else 0
			if kind == "blood":
				g.sfx.play_at("ev_glas", global_position, 0.12, 4.0)
			elif rar >= 2 or kind == "page":
				g.sfx.play_at("knopf_gold", global_position, 0.08, 8.0)
			else:
				g.sfx.play_at("ev_stein", global_position, 0.2, -2.0)
	# ein kleiner Staubhauch am Boden
	var g2 = get_tree().current_scene
	if g2 != null and flug > 0.2 and not _low():
		Wirkung.funkenstoss(g2, global_position + Vector3(0, 0.1, 0), 4, Color(col.lerp(Color.WHITE, 0.5), 0.5), Vector3.UP, 80.0, 1.5, -2.0, 0.18, 0.35)

# Schilder, die einander überdecken, rücken nach oben: von unten (der Kamera am nächsten) nach oben gestapelt,
# gemessen im Bild. Gilt für alle liegenden Gegenstände zusammen.
static func schilder_ordnen(tree: SceneTree) -> void:
	var cam := tree.root.get_viewport().get_camera_3d() if tree.root else null
	if cam == null:
		return
	var liste := []
	for b in tree.get_nodes_in_group("beute_schild"):
		var l: Label3D = b.schild
		if l == null or not l.visible or cam.is_position_behind(l.global_position):
			continue
		var p := cam.unproject_position(l.global_position)
		var oben := cam.unproject_position(l.global_position + cam.global_transform.basis.y * 0.5)
		var px_m := maxf(1.0, (oben - p).length() / 0.5)       # Bildpunkte je Meter an dieser Stelle
		var px_s := px_m * l.pixel_size                        # Bildpunkte je Schildpixel
		var f: Font = l.font if l.font else ThemeDB.fallback_font
		var breit := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * px_s + 8.0
		var hoch := l.font_size * 1.05 * px_s
		liste.append({"b": b, "p": p, "w": breit, "h": hoch, "s": px_s})
	liste.sort_custom(func(a, c): return a.p.y > c.p.y)
	var platz := []
	for e in liste:
		var y: float = e.p.y
		var wieder := true
		var runden := 0
		while wieder and runden < 12:
			wieder = false
			runden += 1
			for r in platz:
				if absf(e.p.x - r.x) < (e.w + r.w) * 0.5 and absf(y - r.y) < (e.h + r.h) * 0.5:
					y = r.y - (e.h + r.h) * 0.5 - 1.0
					wieder = true
		platz.append({"x": e.p.x, "y": y, "w": e.w, "h": e.h})
		e.b.schild_ziel = (e.p.y - y) / e.s
