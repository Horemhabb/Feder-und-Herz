class_name Leistung extends Node
# Messlauf der Bildrate (4.6.2, „-- --neu --leistung“, „--leistung=1,2“ für bestimmte Stunden): Was kostet ein Bild
# während des Spielens? Je Stunde derselbe Plan: Start am Eingang, Laufen durchs Freiland, Kampf mit einem Rudel,
# Beute am Boden, ein Champion, unten in der Nebengruft der Lichtkreis. Je Abschnitt stehen im Ergebnis:
# Bildzeit (Mittel und 95. Perzentil), Zeichenaufrufe, Objekte und Dreiecke je Bild, Skriptzeit je Teil
# (Protokoll.zeit) und die Zahl der Knoten im Bild nach Art (Pflanzen, Felsen, Lichter …).
# Weitere Schalter:
#   --stufe=<0..3>  misst auf dieser Grafikstufe (Vorgabe 0, Hoch)
#   --zerlegen      dazu im Freiland: was kostet welcher Teil (Pflanzen, Gelände, Schatten, Lichter …) einzeln
#   --vergleich     im Freiland und im Kampf abwechselnd die Schatten wie vor 4.6.2 (Mond und Laterne, 70 m) und wie
#                   jetzt (bildrate.gd): gemessen im selben Lauf, so stört es nicht, wenn der Rechner nebenher arbeitet
# Ohne Grafikkarte (xvfb, llvmpipe) sind die Millisekunden groß; aussagekräftig sind die Verhältnisse und die Zahl der
# Zeichenaufrufe. Ergebnis auch in test_out/leistung/leistung_s<Stufe>.txt. Braucht einen Bildschirm
# (tools/godot_lauf.sh --bild --path . -- --neu --leistung=1 --seed=1).

const AUS := "res://test_out/leistung"

var zeilen := PackedStringArray()
var messen := false
var bildzeiten: Array = []
var zuletzt := 0
var info := {}
const ARTEN := {"3d": RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, "schatten": RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, "ui": RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS}
var stufe := 0
var ergebnisse := {}   # Abschnitt → {ms, p95, draw}

func g() -> Node:
	return get_tree().current_scene

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

static func laeuft() -> bool:
	for a in OS.get_cmdline_user_args():
		if a == "--leistung" or a.begins_with("--leistung="):
			return true
	return false

func stunden() -> Array:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--leistung="):
			return Array(a.substr(11).split(",", false)).map(func(s): return clampi(int(s), 1, Stunden.HOURS))
	return [1]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stufe="):
			stufe = clampi(int(a.substr(8)), 0, 3)
	run.call_deferred()

func schreib(z: String) -> void:
	print(z)
	zeilen.append(z)

func _process(_d: float) -> void:
	var jetzt := Time.get_ticks_usec()
	if messen and zuletzt > 0:
		bildzeiten.append((jetzt - zuletzt) / 1000.0)
		info.draw += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		info.obj += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		info.prim += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var vp := get_viewport().get_viewport_rid()
		for a in ARTEN:
			info["z_" + a] += RenderingServer.viewport_get_render_info(vp, ARTEN[a], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			info["o_" + a] += RenderingServer.viewport_get_render_info(vp, ARTEN[a], RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)
	zuletzt = jetzt

# einen Abschnitt messen; waehrend: wird jedes Bild gerufen (Figur bewegen, Fähigkeiten …)
func abschnitt(name: String, dauer: float, waehrend := Callable()) -> Dictionary:
	await get_tree().process_frame
	await get_tree().process_frame
	bildzeiten.clear()
	info = {"draw": 0, "obj": 0, "prim": 0, "z_3d": 0, "z_schatten": 0, "z_ui": 0, "o_3d": 0, "o_schatten": 0, "o_ui": 0}
	var z0: Dictionary = Protokoll.zeiten.duplicate()
	var p0 := Engine.get_physics_frames()
	Protokoll.rechenzeit.abholen()
	zuletzt = 0
	messen = true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < dauer * 1000.0:
		await get_tree().process_frame
		if waehrend.is_valid():
			waehrend.call()
	messen = false
	var n := maxi(1, bildzeiten.size())
	var sortiert := bildzeiten.duplicate()
	sortiert.sort()
	var mittel := 0.0
	for b in bildzeiten:
		mittel += b
	mittel /= n
	var p95: float = sortiert[mini(sortiert.size() - 1, int(sortiert.size() * 0.95))] if not sortiert.is_empty() else 0.0
	# Ruckler: Bilder, die mehr als doppelt so lang dauern wie das mittlere (Shader übersetzen, Aufbau, Müllabfuhr …)
	var median: float = sortiert[sortiert.size() / 2] if not sortiert.is_empty() else 0.0
	var ruckler := sortiert.filter(func(b): return b > median * 2.0).size()
	var teile := []
	for k in Protokoll.zeiten:
		var d: float = (Protokoll.zeiten[k] - z0.get(k, 0)) / 1000.0 / n
		if d >= 0.05:
			teile.append([k, d])
	teile.sort_custom(func(a, b): return a[1] > b[1])
	var skript := 0.0
	for t in teile:
		skript += t[1]
	var r := {"ms": mittel, "p95": p95, "draw": info.draw / n, "obj": info.obj / n, "prim": info.prim / n, "skript": skript,
		"z3d": info.z_3d / n, "zsch": info.z_schatten / n, "zui": info.z_ui / n, "o3d": info.o_3d / n, "osch": info.o_schatten / n,
		"schritte": float(Engine.get_physics_frames() - p0) / n, "bilder": n, "ruckler": ruckler}
	schreib("LEISTUNG %-14s Bild %6.1f ms (95 %%: %6.1f) · Zeichenaufrufe %4d (3D %d, Schatten %d, Oberfläche %d) · Objekte 3D %d, Schatten %d · Dreiecke %7d · Skript %.1f ms (%.1f Physikschritte) · %d Bilder, %d Ruckler" % [
		name, mittel, p95, r.draw, r.z3d, r.zsch, r.zui, r.o3d, r.osch, r.prim, skript, r.schritte, n, ruckler])
	if not teile.is_empty():
		schreib("    Teile (ms je Bild): " + ", ".join(teile.map(func(t): return "%s %.2f" % [t[0], t[1]])))
	r["rechenzeit"] = Protokoll.rechenzeit.abholen()
	schreib("    " + Rechenzeit.text(r.rechenzeit))
	ergebnisse[name] = r
	return r

# was steht im Bild? Sichtbare Körper nach Art, grob über Netz und Stoff erkannt
func zaehlen(G: Node, alle := false) -> String:
	var arten := {}
	var cam: Camera3D = G.cam
	var frust := cam.get_frustum()
	for n in G.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var aabb: AABB = gi.global_transform * gi.get_aabb()
		var drin := true
		for pl in frust:
			var c := aabb.get_center()
			var e := aabb.size * 0.5
			var r := absf(pl.normal.x) * e.x + absf(pl.normal.y) * e.y + absf(pl.normal.z) * e.z
			if pl.distance_to(c) > r:
				drin = false
				break
		if not drin and not alle:
			continue
		var art := art_von(gi)
		arten[art] = arten.get(art, 0) + 1
	var schl := arten.keys()
	schl.sort_custom(func(a, b): return arten[a] > arten[b])
	var lichter := 0
	var schatten := 0
	for l in G.find_children("*", "Light3D", true, false):
		if l.is_visible_in_tree():
			lichter += 1
			if l.shadow_enabled:
				schatten += 1
	return "Lichter %d (mit Schatten %d) · %s: %s" % [lichter, schatten, "in der Welt" if alle else "im Bild", ", ".join(schl.slice(0, 16).map(func(k): return "%s %d" % [k, arten[k]]))]

func art_von(gi: GeometryInstance3D) -> String:
	if gi is MultiMeshInstance3D:
		return "MultiMesh"
	if gi is CPUParticles3D or gi is GPUParticles3D:
		return "Teilchen"
	if gi is Label3D:
		return "Label3D"
	if gi is Sprite3D:
		return "Sprite3D"
	if gi is MeshInstance3D:
		var mi := gi as MeshInstance3D
		if mi.get_meta("gelaende_fest", false):
			return "Gelände"
		var m: Material = mi.material_override
		if m == null and mi.mesh and mi.mesh.get_surface_count() > 0:
			m = mi.mesh.surface_get_material(0)
		if m is ShaderMaterial and (m as ShaderMaterial).shader:
			var pfad: String = (m as ShaderMaterial).shader.resource_path
			if pfad.begins_with("res://") and not pfad.contains("::"):
				return pfad.get_file().get_basename()
			return "Shader " + (m as ShaderMaterial).shader.code.substr(0, 60).get_slice("\n", 1).strip_edges().left(28)
		if mi.get_parent() is Skeleton3D or mi.skeleton != NodePath():
			return "Figurenteil"
		if mi.mesh is ArrayMesh and mi.mesh.get_surface_count() > 1:
			return "Mesh %d Stoffe" % mi.mesh.get_surface_count()
		return "Mesh"
	return gi.get_class()

# verschiedene Shader, grob: eigene Shader nach Pfad oder Code, StandardMaterial3D nach den Merkmalen, aus denen Godot
# seinen Shader baut (Durchsicht, Schattierung, Texturen, Leuchten, Plakat …)
func shader_arten(G: Node) -> int:
	var arten := {}
	for n in G.find_children("*", "GeometryInstance3D", true, false):
		var mats := []
		if n.material_override:
			mats.append(n.material_override)
		elif n is MeshInstance3D and n.mesh:
			for i in n.mesh.get_surface_count():
				var m: Material = n.get_active_material(i)
				if m:
					mats.append(m)
		elif n is CPUParticles3D and n.mesh:
			for i in n.mesh.get_surface_count():
				if n.mesh.surface_get_material(i):
					mats.append(n.mesh.surface_get_material(i))
		for m in mats:
			if m is ShaderMaterial and m.shader:
				arten[m.shader.get_instance_id()] = true
			elif m is BaseMaterial3D:
				var b: BaseMaterial3D = m
				arten["%d|%d|%d|%d|%d|%s|%s|%s|%s|%d|%d|%s|%s" % [b.transparency, b.shading_mode, b.blend_mode, b.cull_mode, b.billboard_mode,
					b.albedo_texture != null, b.normal_enabled, b.emission_enabled, b.vertex_color_use_as_albedo, b.texture_filter, b.depth_draw_mode,
					b.uv1_triplanar, b.alpha_scissor_threshold if b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.0]] = true
	return arten.size()

func zur_tafel(alt_id: int, max_s := 120.0) -> Node:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < max_s * 1000.0:
		await wait(0.25)
		var G := g()
		if G != null and G.get_instance_id() != alt_id and G.get("hud") != null and G.hud.overlay != null:
			return G
	return null

func freimachen(G: Node) -> void:
	if G.hud.overlay != null and not G.hud.get("menu_open"):
		G.hud._close()
	if G.hud.overlay == null:
		get_tree().paused = false

func ruhig(G: Node) -> void:
	G.hero.inv = 9999.0
	G.hero.hp = G.hero.max_hp

# die Figur mit dem linken Stick laufen lassen (wie ein Spieler, mit Wänden und Bewegung)
func stick(d: Vector3) -> void:
	var v := Vector2(d.dot(Vector3(1, 0, -1).normalized()), d.dot(Vector3(1, 0, 1).normalized()))
	if v.length() > 0.01:
		v = v.normalized()
	for ax in [[JOY_AXIS_LEFT_X, v.x], [JOY_AXIS_LEFT_Y, v.y]]:
		var e := InputEventJoypadMotion.new()
		e.device = 0
		e.axis = ax[0]
		e.axis_value = ax[1]
		Input.parse_input_event(e)

func erstes_rudel(G: Node) -> Foe:
	var liste: Array = G.foes.filter(func(f): return f.kind != "boss" and f.state != Foe.St.DEAD and not f.hidden and f.pack != 99)
	var gross: Array = liste.filter(func(f): return liste.filter(func(o): return o.pack == f.pack).size() >= 3)
	if not gross.is_empty():
		liste = gross
	var fern: Array = liste.filter(func(f): return f.global_position.distance_to(G.start_pos) > 20.0)
	if not fern.is_empty():
		liste = fern
	liste.sort_custom(func(a, b): return a.global_position.distance_to(G.start_pos) < b.global_position.distance_to(G.start_pos))
	return liste[0] if not liste.is_empty() else null

func platz_vor(G: Node, ziel: Vector3, r: float) -> Vector3:
	for rr in [r, r * 0.7, r * 1.3, r * 0.5]:
		for i in 16:
			var q: Vector3 = ziel + Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * rr
			if G.walkable(ziel, q) and G.sees(q, ziel) and not G.astar.is_point_solid(G._sub(q)):
				return q
	return Vector3.INF

# einem Weg folgen (Stick), solange die Zeit läuft
var _weg := PackedVector3Array()
var _wi := 0
func weg_folgen(G: Node) -> void:
	var h: Hero = G.hero
	while _wi < _weg.size() and Vector2(_weg[_wi].x - h.global_position.x, _weg[_wi].z - h.global_position.z).length() < 1.2:
		_wi += 1
	if _wi >= _weg.size():
		stick(Vector3.ZERO)
		return
	var d := _weg[_wi] - h.global_position
	d.y = 0
	stick(d.normalized())

var _cast_t := 0
func faehigkeiten(G: Node) -> void:
	if Time.get_ticks_msec() - _cast_t < 700:
		return
	_cast_t = Time.get_ticks_msec()
	var h: Hero = G.hero
	h.en = 100.0
	var ziel: Foe = G._auto_target()
	if ziel:
		h.aim = ziel.global_position
	for id in h.ORDER:
		if id != "potion" and Spiel.gelernt(id) and h.cast(id):
			break

func run() -> void:
	await wait(1.6)
	var G := g()
	Protokoll.set_process(false)   # der Abschnittszähler des Protokolls leert sonst die Teilzeiten mittendrin
	schreib("LEISTUNG Fassung %s · Grafik %s · Fenster %s · Stufe %d · Stunden %s" % [Spiel.FASSUNG, RenderingServer.get_video_adapter_name(), str(DisplayServer.window_get_size()), stufe, str(stunden())])
	var id0 := G.get_instance_id()
	G.hud.press_primary()
	await wait(0.8)
	if is_instance_valid(G) and g() == G:
		G.hud.press_primary()   # seit 4.5 erst der Vorhang, dann die Wahl der Figur
	G = await zur_tafel(id0)
	if G == null:
		schreib("LEISTUNG FEHLER: die erste Stunde stand nicht")
		return ende()
	for st in stunden():
		if Spiel.fall != st:
			var id1 := G.get_instance_id()
			G.go_hour(st)
			G = await zur_tafel(id1)
			if G == null:
				schreib("LEISTUNG FEHLER: Stunde %d stand nicht" % st)
				return ende()
		await stunde_messen(G, st)
		G = g()
	ende()

func stunde_messen(G: Node, st: int) -> void:
	G.auto_low_done = true
	if G.has_method("guete_setzen"):
		G.guete_setzen(stufe, "Messlauf")
	else:
		G.set_low(stufe >= 1, true)   # ältere Fassungen (Vergleich mit 4.4.1) kannten nur hoch und niedrig
	Spiel.merke("akt_%d_n%d" % [Stunden.akt(Spiel.fall), Stunden.night_of(Spiel.fall)])
	Spiel.lvl = maxi(Spiel.lvl, 8)
	Spiel.auto_lernen()
	Spiel.calc()
	await wait(0.3)
	G.hud.press_primary()
	await wait(0.3)
	G.orte.auto = false
	G.leben.stumm = true
	for c in G.chests:
		c.open = true
	G.hero.apply_stats(true)
	ruhig(G)
	await wait(1.5)
	freimachen(G)
	ruhig(G)
	var k := "S%d " % st
	schreib("LEISTUNG Stunde %d (%s): %s" % [st, "Dungeon" if G.karte.indoor else "Freiland", zaehlen(G)])
	schreib("    %s" % zaehlen(G, true))
	schreib("    Shader-Arten in der Welt (jede wird beim ersten Zeichnen übersetzt, im Browser langsam): %d" % shader_arten(G))
	await abschnitt(k + "start", 3.0)
	# Laufen: vom Eingang zum ersten großen Rudel, 9 m davor anhalten
	var f: Foe = erstes_rudel(G)
	if f:
		_weg = G.find_path(G.hero.global_position, f.global_position)
		while _weg.size() > 1 and _weg[-1].distance_to(f.global_position) < 11.0:
			_weg.remove_at(_weg.size() - 1)
		_wi = 0
		var start: Vector3 = G.hero.global_position
		await abschnitt(k + "laufen", 6.0, func(): weg_folgen(G); ruhig(G))
		stick(Vector3.ZERO)
		schreib("    gelaufen %.0f m · %s" % [start.distance_to(G.hero.global_position), zaehlen(G)])
		if "--zerlegen" in OS.get_cmdline_user_args():
			await zerlegen(G)
		if "--vergleich" in OS.get_cmdline_user_args():
			await vergleich(G, "laufen")
		# Kampf: das Rudel wacht auf, die Figur greift von selbst an und wirkt ihre Fähigkeiten
		var wo := platz_vor(G, f.global_position, 7.0)
		if wo != Vector3.INF:
			G.hero.global_position = wo
		G.wake_pack(f.pack)
		await wait(1.0)
		await abschnitt(k + "kampf", 7.0, func(): ruhig(G); faehigkeiten(G))
		if "--vergleich" in OS.get_cmdline_user_args():
			await vergleich(G, "kampf", func(): ruhig(G); faehigkeiten(G))
		schreib("    %s" % zaehlen(G))
		# Beute: alle des Rudels fallen, die Beute liegt mit Schildern am Boden
		for o in G.foes.filter(func(x): return x.pack == f.pack and x.state != Foe.St.DEAD):
			o.hit(1e9, G.hero.global_position)
		await wait(1.5)
		await abschnitt(k + "beute", 4.0, func(): ruhig(G))
		schreib("    Beute am Boden %d · %s" % [G.loot.filter(func(b): return is_instance_valid(b)).size(), zaehlen(G)])
	# Champion mit zwei Eigenschaften
	var art := ""
	for o in G.foes:
		if o.kind != "boss":
			art = o.kind
			break
	if art != "":
		Affixe.vorgabe = ["glut", "feder"]
		var wo2 := platz_vor(G, G.hero.global_position, 6.0)
		var c: Foe = G._spawn(art, wo2 if wo2 != Vector3.INF else G.hero.global_position + Vector3(4, 0, 0), 96, "zaeh", G.hdef)
		Affixe.vorgabe = []
		await wait(0.3)
		c.wake()
		await abschnitt(k + "champion", 6.0, func(): ruhig(G); faehigkeiten(G))
		c.hit(1e9, G.hero.global_position)
	# Gruft: hinab, im Lichtkreis stehen und ein Stück gehen
	var gr = G.get("gruft")   # untypisiert: der Messlauf läuft auch in Fassungen ohne Grüfte (Vergleich)
	if gr != null and gr.hat_eingang():
		for o in G.foes:
			if o.state == Foe.St.FIGHT:
				o.hit(1e9, G.hero.global_position)
		await wait(1.0)
		G.hero.global_position = gr.eingang.vorn
		await gr.hinab(false)
		await wait(1.5)
		freimachen(G)
		ruhig(G)
		schreib("LEISTUNG Gruft (%s): %s" % [gr.art, zaehlen(G)])
		_weg = G.find_path(G.hero.global_position, gr.hebel.pos)
		_wi = 0
		await abschnitt(k + "gruft", 6.0, func(): weg_folgen(G); ruhig(G))
		stick(Vector3.ZERO)
		G.hero.global_position = gr.schacht.pos if gr.schacht.has("pos") else G.hero.global_position
		await gr.hinauf(false)
		await wait(1.0)

# bildrate.gd über den Pfad (der Messlauf läuft auch in älteren Fassungen ohne sie)
func _bildrate():
	return load("res://scripts/bildrate.gd") if ResourceLoader.exists("res://scripts/bildrate.gd") else null

# vorher und nachher im selben Lauf: dreimal abwechselnd je 2,5 s
func vergleich(G: Node, was: String, waehrend := Callable()) -> void:
	# --probe=gelaende: Gelände ohne Schattenwurf; --probe=lichter: 8 statt 14 Lichter; sonst die Schatten wie vor 4.6.2
	var probe := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe="):
			probe = a.substr(8)
	var umschalten := func(vorher: bool) -> void:
		match probe:
			"gelaende":
				for n in G.find_children("*", "GeometryInstance3D", true, false):
					if n.get_meta("gelaende_fest", false) and n is MeshInstance3D:
						n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if vorher else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"lichter":
				G.guete = 0 if vorher else 1
				G._spar_tick()
			"paraboloid":
				# beide Lichter mit Schatten; vorher die Laterne als Würfel (sechs Bilder), jetzt als Doppel-Paraboloid (zwei)
				G.moon.shadow_enabled = true
				G.hero.lantern.shadow_enabled = true
				G.hero.lantern.omni_shadow_mode = OmniLight3D.SHADOW_CUBE if vorher else OmniLight3D.SHADOW_DUAL_PARABOLOID
			"laterne":
				# vorher: nur der Mond (jetzt); jetzt: dazu die Laterne, ohne dass Gelände und Kleinkram für sie Schatten werfen
				for n in G.find_children("*", "GeometryInstance3D", true, false):
					if n.get_meta("gelaende_fest", false):
						n.layers = n.layers | (1 << 10)
				G.hero.lantern.shadow_caster_mask = 0xFFFFF & ~2 & ~(1 << 10)
				G.hero.lantern.shadow_enabled = not vorher
			_:
				if vorher and not G.low_gfx:
					G.moon.directional_shadow_max_distance = 70.0
					G.moon.shadow_enabled = true
					G.hero.lantern.shadow_enabled = true
				else:
					var br = _bildrate()
					G.moon.directional_shadow_max_distance = br.MOND_WEITE
					br.schatten(G)
	var summe := {"vorher": [0.0, 0.0, 0.0], "jetzt": [0.0, 0.0, 0.0]}
	for runde in 3:
		for art in ["vorher", "jetzt"]:
			umschalten.call(art == "vorher")
			var r: Dictionary = await abschnitt("V %s %s" % [was, art], 2.5, waehrend)
			summe[art][0] += r.ms / 3.0
			summe[art][1] += r.draw / 3.0
			summe[art][2] += r.prim / 3.0
	if probe != "":
		umschalten.call(probe == "lichter")   # Lichter: wie die Stufe sie will; Gelände: wie gebaut (wirft Schatten)
	schreib("    VERGLEICH %s%s: vorher %.1f ms, %d Zeichenaufrufe, %d Dreiecke · jetzt %.1f ms, %d Zeichenaufrufe, %d Dreiecke · %.0f %% der Bildzeit" % [
		was, (" (" + probe + ")") if probe != "" else "", summe.vorher[0], summe.vorher[1], summe.vorher[2], summe.jetzt[0], summe.jetzt[1], summe.jetzt[2], 100.0 * summe.jetzt[0] / maxf(0.001, summe.vorher[0])])

# Freiland zerlegt: je einen Teil abschalten und messen, was das Bild dann kostet (danach wieder an)
func zerlegen(G: Node) -> void:
	var basis: Dictionary = await abschnitt("Z alles an", 2.5)
	var gruppen := {}
	for n in G.find_children("*", "GeometryInstance3D", true, false):
		if n.is_visible_in_tree():
			var a := art_von(n)
			if not gruppen.has(a):
				gruppen[a] = []
			gruppen[a].append(n)
	var schl := gruppen.keys()
	schl.sort_custom(func(a, b): return gruppen[a].size() > gruppen[b].size())
	for a in schl.slice(0, 10):
		for n in gruppen[a]:
			n.visible = false
		var r: Dictionary = await abschnitt("Z ohne " + a, 2.0)
		schreib("    → %s (%d Knoten): %.1f ms, %d Zeichenaufrufe" % [a, gruppen[a].size(), basis.ms - r.ms, basis.draw - r.draw])
		for n in gruppen[a]:
			n.visible = true
	var mond_vor: bool = G.moon.shadow_enabled
	var lat_vor: bool = G.hero.lantern.shadow_enabled
	G.moon.shadow_enabled = false
	var r2: Dictionary = await abschnitt("Z ohne Mondschatten", 2.0)
	schreib("    → Mondschatten: %.1f ms, %d Zeichenaufrufe" % [basis.ms - r2.ms, basis.draw - r2.draw])
	G.moon.shadow_enabled = mond_vor
	G.hero.lantern.shadow_enabled = not lat_vor
	var r3: Dictionary = await abschnitt("Z ohne Laternenschatten", 2.0)
	schreib("    → Laternenschatten %s: %.1f ms, %d Zeichenaufrufe" % ["an statt aus" if not lat_vor else "aus", basis.ms - r3.ms, basis.draw - r3.draw])
	G.hero.lantern.shadow_enabled = lat_vor
	var aus := []
	for l in G.find_children("*", "OmniLight3D", true, false):
		if l.visible and l != G.hero.lantern:
			l.visible = false
			aus.append(l)
	var r4: Dictionary = await abschnitt("Z ohne Lichter", 2.0)
	schreib("    → %d Lichter (ohne Laterne): %.1f ms, %d Zeichenaufrufe" % [aus.size(), basis.ms - r4.ms, basis.draw - r4.draw])
	for l in aus:
		l.visible = true
	schreib("    Oberfläche (sichtbare Teile je Gruppe): " + ui_zaehlen(G))
	schreib("    Oberfläche (Zeichenaufrufe je Gruppe): " + await ui_aufrufe(G))
	G.hud.root.visible = false
	var r5: Dictionary = await abschnitt("Z ohne Oberfläche", 2.0)
	schreib("    → Oberfläche: %.1f ms" % (basis.ms - r5.ms))
	G.hud.root.visible = true
	G.env.glow_enabled = false
	var r6: Dictionary = await abschnitt("Z ohne Glühen", 2.0)
	schreib("    → Glühen: %.1f ms" % (basis.ms - r6.ms))
	G.env.glow_enabled = true
	var sk := get_viewport().scaling_3d_scale
	get_viewport().scaling_3d_scale = sk * 0.5
	var r7: Dictionary = await abschnitt("Z 3D halb", 2.0)
	schreib("    → halbe 3D-Auflösung: %.1f ms" % (basis.ms - r7.ms))
	get_viewport().scaling_3d_scale = sk

# die Oberfläche: wie viele sichtbare Teile hat jede Gruppe (jeder Teil ist ein eigener Auftrag an die Grafik)
func ui_zaehlen(G: Node) -> String:
	var out := []
	for c in G.hud.root.get_children():
		if c is CanvasItem and c.is_visible_in_tree():
			var n: int = 1 + c.find_children("*", "CanvasItem", true, false).filter(func(x): return x.is_visible_in_tree()).size()
			out.append([("%s(%s)" % [c.name, c.get_class()]).left(40), n])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return ", ".join(out.slice(0, 14).map(func(e): return "%s %d" % e))

# Zeichenaufrufe der Oberfläche je Gruppe: Gruppe ausblenden, zählen, wieder einblenden (genau, ohne Zeitmessung)
func ui_aufrufe(G: Node) -> String:
	var vp := get_viewport().get_viewport_rid()
	var zaehl := func() -> float:
		var z := 0.0
		for i in 3:
			await get_tree().process_frame
		for i in 4:
			await get_tree().process_frame
			z += RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		return z / 4.0
	var alle: float = await zaehl.call()
	var out := []
	for c in G.hud.root.get_children():
		if c is CanvasItem and c.visible:
			c.visible = false
			var ohne: float = await zaehl.call()
			c.visible = true
			if alle - ohne >= 2.0:
				out.append([("%s(%s)" % [c.name, c.get_class()]).left(34), alle - ohne])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return "gesamt %.0f · " % alle + ", ".join(out.map(func(e): return "%s %.0f" % e))

func ende() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(AUS))
	var f := FileAccess.open("%s/leistung_s%d.txt" % [AUS, stufe], FileAccess.WRITE)
	if f:
		f.store_string("\n".join(zeilen) + "\n")
	print("LEISTUNG fertig")
	Protokoll.set_process(true)
	get_tree().quit(0)
