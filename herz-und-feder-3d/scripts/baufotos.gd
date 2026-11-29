extends Node
# Fotos der Baukunst (Start mit „-- --neu --baufotos=1,2,3 --seed=1“, braucht einen Bildschirm): je Stunde ein Überblick
# in Spielsicht, Nahaufnahmen von Häusern (von oben schräg, die Mauer davor ausgespart wie im Spiel), von Türen (von
# außen, auf Augenhöhe eines Kameramanns) und vom Raum des Hüters nach seinem Fall, mit Pforte und Säulengang.
# Ohne Oberfläche, das Spiel steht still. Bilder nach test_out/baufotos/. Gedacht für die Arbeit an Mauern und Häusern.

const AUS := "res://test_out/baufotos"
var bilder := 0

func g() -> Node:
	return get_tree().current_scene

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
	for i in 3:
		await get_tree().process_frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()

func stunden() -> Array:
	var out: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--baufotos="):
			for t in a.substr(11).split(",", false):
				out.append(int(t))
	return out if not out.is_empty() else [1, 2, 3]

func auf_tafel(alt: Node) -> Node:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000:
		await wait(0.25)
		var G := g()
		if G != null and G != alt and G.get("hud") != null and G.hud.overlay != null:
			return G
	return null

# Kamera von „von“ auf „auf“; ausgespart wird, was zwischen Kamera und „frei“ steht (wie sonst vor der Figur)
func blick(G: Node, von: Vector3, auf: Vector3, frei: Vector3, fov := 30.0) -> void:
	G.cam.global_position = von
	G.cam.look_at(auf, Vector3.UP)
	G.cam.fov = fov
	RenderingServer.global_shader_parameter_set("cut_cam", von)
	RenderingServer.global_shader_parameter_set("cut_hero", frei)

func shot(name: String) -> void:
	await wait(0.35)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(AUS))
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("  FEHLER  kein Bild: ", name)
		return
	img.save_png("%s/%s.png" % [AUS, name])
	bilder += 1
	print("  ok      ", name)

func run() -> void:
	await wait(1.6)
	var G := g()
	# Zwischensequenzen nehmen sonst die Kamera (nach dem Fall des Hüters): als gesehen vermerken
	for p in Szenen.LISTE:
		Spiel.merke("sz_" + p[0])
	G.hud.press_primary()
	G = await auf_tafel(G)
	if G == null:
		get_tree().quit(1)
		return
	for h in stunden():
		if Spiel.fall != h:
			G.go_hour(h)
			G = await auf_tafel(G)
			if G == null:
				get_tree().quit(1)
				return
		G.guete_von_hand(0)
		Spiel.merke("akt_%d_n%d" % [Stunden.akt(Spiel.fall), Stunden.night_of(Spiel.fall)])
		await wait(0.3)
		G.hud.press_primary()
		G.orte.auto = false
		await wait(1.2)
		if G.hud.overlay != null:
			G.hud._close()
		get_tree().paused = false
		G.hero.inv = 9999.0
		await stunde(G, h)
	print("BAUFOTOS: %d Bilder" % bilder)
	get_tree().quit(0)

func stunde(G: Node, h: int) -> void:
	var k: Karte = G.karte
	var C := Karte.CELL
	var off: Vector3 = Vector3(14.5, 27.0, 14.5) * G.NAH
	G.hud.visible = false
	# Die Pforte wächst ohne Kampf (sein Fall spielt eine Szene mit eigener Kamera); alle Gegner aus dem Bild
	G._build_gate(Welt.cell_pos(k.lair))
	await wait(3.6)
	for f in G.foes:
		if is_instance_valid(f):
			f.visible = false
			f.process_mode = Node.PROCESS_MODE_DISABLED
	G.hero.global_position = Vector3(-50, 0, -50)
	await wait(0.6)
	get_tree().paused = true
	var hud_cl: CanvasLayer = G.hud
	hud_cl.visible = false
	var lair := Welt.cell_pos(k.lair)
	# Raum des Hüters: Spielsicht etwas näher, und ein flacher Blick über die Arena
	blick(G, lair + off * 0.95, lair + Vector3(0, 1, 0), lair + Vector3(0, 0.5, 0))
	await shot("stunde_%02d_hueter_spiel" % h)
	var zu := (Welt.cell_pos(k.start) - lair)
	zu.y = 0
	zu = zu.normalized()
	blick(G, lair + zu * 15.0 + Vector3(4, 7.5, 4), lair + Vector3(0, 1.8, 0), lair + Vector3(0, -40, 0), 42.0)
	await shot("stunde_%02d_hueter_flach" % h)
	if k.indoor:
		var s := Welt.cell_pos(k.start)
		blick(G, s + off * 0.55, s + Vector3(0, 1, 0), s)
		await shot("stunde_%02d_start_nah" % h)
		# die erste Säule im Raum (Halle) aus der Nähe
		for r in k.rooms:
			if r.shape == "hall" and r.kind != "boss":
				var p := Welt.cell_pos(Vector2(r.x + 2.5, r.y + 2.5))
				blick(G, p + Vector3(5, 5, 5), p + Vector3(0, 2.0, 0), p + Vector3(0, -40, 0), 40.0)
				await shot("stunde_%02d_saeule" % h)
				break
	else:
		var s := Welt.cell_pos(k.start)
		blick(G, s + off * 1.3, s + Vector3(18, 0, 0), s + Vector3(18, -40, 0))
		await shot("stunde_%02d_dorf" % h)
		var arten := {}
		var n := 0
		for b in k.bauten:
			if arten.has(b.art) and arten[b.art] >= 2 or b.art == "kapelle":
				continue
			arten[b.art] = arten.get(b.art, 0) + 1
			n += 1
			if n > 6:
				break
			var m := Vector3((b.x + b.w / 2.0) * C, 0, (b.y + b.h / 2.0) * C)
			blick(G, m + off * 0.62, m + Vector3(0, 0.5, 0), m)
			await shot("stunde_%02d_haus_%d_%s" % [h, n, b.get("zweck", b.art)])
			var td: Dictionary = k.tueren[b.tuer]
			var d := Vector3(td.p.x * C, 0, td.p.y * C)
			var raus := -Vector3(td.innen.x, 0, td.innen.y)
			var quer := Vector3(raus.z, 0, -raus.x)
			blick(G, d + raus * 7.5 + quer * 2.5 + Vector3(0, 4.2, 0), d + Vector3(0, 1.3, 0), d + Vector3(0, -40, 0), 40.0)
			await shot("stunde_%02d_haus_%d_tuer" % [h, n])
	G.hud.visible = true
	get_tree().paused = false
